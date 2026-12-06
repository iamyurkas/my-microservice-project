# Lesson 7 — EKS + ECR + Django Helm chart

Terraform provisions an AWS network, a private ECR repository, an EKS control plane and an EKS managed node group. The Helm chart deploys the Django application from lesson 4, a demo-only PostgreSQL instance, a public LoadBalancer, ConfigMap, Secret reference, and an HPA (2–6 Pods at >70% requested CPU utilisation).

## Important context

The lesson-5 VPC and its S3/DynamoDB backend were intentionally destroyed after verification. This project therefore **recreates the same topology and CIDR ranges**, not the exact same AWS resource IDs. It must first bootstrap a fresh backend.

**Billing warning:** EKS costs $0.10/hour for the standard control plane **plus** two EC2 worker instances, NAT Gateway, public IPv4, a Load Balancer, and data transfer. AWS charges while resources exist. Do not create resources until you can test and tear them down. Set a budget alert if desired.

**Lab limitations:** one NAT Gateway for 3 AZs, broad Kubernetes API CIDR default, `DJANGO_ALLOWED_HOSTS="*"`, demonstration PostgreSQL with `emptyDir` (data loss on Pod replacement), no TLS, no external DNS, no production backups. This meets learning requirements; it is not a production design.

## Structure

```text
lesson-7/
  main.tf backend.tf variables.tf outputs.tf .gitignore
  modules/
    s3-backend/{s3.tf,dynamodb.tf,variables.tf,outputs.tf}
    vpc/{vpc.tf,routes.tf,variables.tf,outputs.tf}
    ecr/{ecr.tf,variables.tf,outputs.tf}
    eks/{eks.tf,variables.tf,outputs.tf}
  charts/django-app/
    Chart.yaml values.yaml
    templates/{_helpers.tpl,configmap.yaml,deployment.yaml,service.yaml,hpa.yaml,postgres.yaml,migrate-job.yaml}
```

## Prerequisites

- WSL Ubuntu with `terraform`, `aws` (AWS CLI v2), `docker` (Docker Desktop WSL integration), `kubectl` and `helm`.
- `AWS_PROFILE=terraform-lesson-5` authenticated IAM user (avoid root). The IAM group policies from lesson 5 allow EC2, S3, DynamoDB, ECR, **but not EKS or IAM role management**. Add a separate narrowly scoped policy allowing EKS cluster/nodegroup CRUD, IAM `CreateRole`/`GetRole`/`AttachRolePolicy`/`DetachRolePolicy`/`DeleteRole`/`PassRole` on `lesson-7-eks-*` roles, `iam:CreateServiceLinkedRole` when needed, and EKS add-on management; see [EKS identity permissions](https://docs.aws.amazon.com/eks/latest/userguide/security-iam.html). Remove expanded lab permissions after cleanup. Never put access keys into the repository.
- Docker daemon running in WSL; AWS account with sufficient quota for 2 `m7i-flex.large` instances in `us-west-2`.
- Use Kubernetes 1.36 (supported EKS release in December 2026); check via `aws eks describe-cluster-versions --region us-west-2` if needed.

## Step 1. Create a new Git branch

```bash
cd ~/my-microservice-project
git switch lesson-5
git pull origin lesson-5
git switch -c lesson-7
# Copy this archive's lesson-7/ folder into the repo root.
cd lesson-7
export AWS_PROFILE=terraform-lesson-5
aws sts get-caller-identity
```

## Step 2. Bootstrap Terraform state (do not deploy EKS yet)

The S3 backend cannot create its own bucket. Start with local state:

```bash
mv backend.tf backend.tf.off
terraform init -reconfigure
terraform fmt -check -recursive
terraform validate
terraform plan -target=module.s3_backend
terraform apply -target=module.s3_backend
```

Review that only **5 S3 + DynamoDB resources** are planned before approving. Then migrate the state to S3:

```bash
cp terraform.tfstate "$HOME/lesson-7-bootstrap.tfstate.backup"
TF_STATE_BUCKET="$(terraform output -raw s3_bucket_url | sed 's#s3://##')"
mv backend.tf.off backend.tf
terraform init -migrate-state -backend-config="bucket=${TF_STATE_BUCKET}"
# If the output command fails due to a backend change, use the known name:
# terraform init -migrate-state -backend-config="bucket=iamyurkas-lesson-7-state-$(aws sts get-caller-identity --query Account --output text)"
terraform state list
```

> Tip: capture the bucket name **before** restoring backend.tf. Terraform may ask whether to copy local state into the S3 backend; answer `yes`. Do not commit local state, backups or `.terraform`.

## Step 3. Provision the cluster

Consider replacing the lab's unrestricted API CIDR with your current public IPv4:

```bash
# Optional (your public IP may change):
export TF_VAR_cluster_public_access_cidrs='["YOUR_PUBLIC_IPV4/32"]'
terraform plan -out=lesson7.tfplan
# CHECK cost and expected EKS/VPC/IAM resources before proceeding.
terraform apply lesson7.tfplan
terraform output
```

This will create a new VPC, NAT Gateway, private-node EKS managed node group (2 × m7i-flex.large) and ECR. Use only with sufficient IAM rights and after reviewing the plan.

## Step 4. Connect kubectl and install Metrics Server

```bash
aws eks update-kubeconfig --region us-west-2 --name lesson-7-eks --profile terraform-lesson-5
kubectl get nodes
# An EKS community add-on provides metrics needed by CPU-based HPA:
aws eks create-addon --cluster-name lesson-7-eks --addon-name metrics-server --region us-west-2 --profile terraform-lesson-5
kubectl -n kube-system get deployment metrics-server
kubectl top nodes
```

If metrics server is already installed, `create-addon` will return a conflict; check the existing add-on instead. Read [AWS Metrics Server docs](https://docs.aws.amazon.com/eks/latest/userguide/metrics-server.html).

## Step 5. Build Django image from lesson 4 and push it to ECR

From repository ROOT (not from lesson-7):

```bash
cd ~/my-microservice-project
export AWS_PROFILE=terraform-lesson-5
REGION=us-west-2
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REPOSITORY="$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/lesson-7-django"
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com"
docker build -t lesson-7-django:v1 ./app
docker tag lesson-7-django:v1 "$REPOSITORY:v1"
docker push "$REPOSITORY:v1"
aws ecr describe-images --repository-name lesson-7-django --region "$REGION"
```

The Django container exposes port 8000 using Gunicorn. The EKS managed node IAM role includes ECR pull permissions.

## Step 6. Create Secret locally (do not commit it)

Django from lesson 4 expects `DJANGO_SECRET_KEY` and `POSTGRES_PASSWORD`. They must NOT be stored in ConfigMap:

```bash
read -rsp 'Postgres password: ' PG_PASSWORD; echo
kubectl create secret generic lesson-7-django-secrets \
  --from-literal=DJANGO_SECRET_KEY="$(python3 -c 'import secrets; print(secrets.token_urlsafe(50))')" \
  --from-literal=POSTGRES_PASSWORD="$PG_PASSWORD"
unset PG_PASSWORD
kubectl get secret lesson-7-django-secrets
```

This is a lab demonstration; on a shared system, use Kubernetes Secrets with external Secrets Manager/CSI and avoid creating sensitive values in shell history or command arguments.

## Step 7. Install Helm chart

```bash
cd ~/my-microservice-project/lesson-7
REPOSITORY=$(terraform output -raw ecr_repository_url)
helm lint charts/django-app --set image.repository="$REPOSITORY"
helm template lesson7 charts/django-app --set image.repository="$REPOSITORY" > /tmp/lesson-7-rendered.yaml
helm upgrade --install lesson7 charts/django-app \
  --set image.repository="$REPOSITORY" --set image.tag=v1 \
  --wait --timeout 15m
kubectl get deployments,pods,svc,hpa
kubectl get svc lesson7-django-app -o wide
kubectl top pods
```

The example Django project has no `/` view, so a 404 on `/` is expected. Use `/admin/login/` to verify a Django HTTP page (`http://<LOAD_BALANCER_DNS>/admin/login/`). The app can take time to become reachable while the AWS LoadBalancer is being provisioned. The HPA needs Metrics Server and CPU `requests`, both addressed in this package.

## Acceptance criteria: verify the live cluster before submitting

**Do not delete the infrastructure until the mentor has confirmed the evidence or assessment is complete.** The required outcome explicitly includes an existing, running EKS cluster, an ECR image, accessible Django application, Helm Deployment/Service/HPA/ConfigMap, and GitHub documentation. Keeping it active incurs EKS, EC2, NAT Gateway, and load-balancer costs. Arrange a short assessment window and clean up after it, rather than submitting an already-deleted cluster.

A Kubernetes `LoadBalancer` Service on AWS normally has a public **load balancer DNS hostname** in its `EXTERNAL-IP` field; the name resolves to public IP addresses, which may change. It is not generally a guaranteed static public IP. Confirm with the mentor only if an actual reserved IP address is strictly required.

Verify your running resources and capture outputs/screenshots:

```bash
aws eks describe-cluster --region us-west-2 --name lesson-7-eks --query 'cluster.status' --output text
kubectl get nodes
aws ecr describe-images --repository-name lesson-7-django --region us-west-2
helm list
kubectl get deployment,service,hpa,configmap
kubectl get pods -o wide
kubectl describe hpa lesson7-django-app
kubectl get svc lesson7-django-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}{"\n"}'
```

The expected outcomes are `ACTIVE` for EKS, `Ready` nodes and Django Pods, a `v1` image tag in ECR, a `LoadBalancer` with a public hostname, ConfigMap referenced from Deployment `envFrom`, and HPA with min=2, max=6, CPU target=70%. HPA *creation* does not prove dynamic scaling: after Metrics Server reports CPU metrics (`kubectl top pods`), demonstrate it responding to real load if requested. For a controlled lab test:

```bash
# In one terminal observe the HPA and pod count:
kubectl get hpa lesson7-django-app -w
# In a second terminal generate a temporary HTTP workload INSIDE the cluster:
kubectl run django-load-test --restart=Never --image=busybox:1.36 \
  -- /bin/sh -c 'while true; do wget -q -O /dev/null http://lesson7-django-app/admin/login/; done'
# Once you have seen the HPA response, stop the load:
kubectl delete pod django-load-test --ignore-not-found
```

If metrics stay below 70%, a single load client may not produce enough CPU usage; scale the load-test clients cautiously or use a controlled load generator, then confirm current/target CPU in `kubectl describe hpa`. Do not claim dynamic scaling unless the Pod count actually changed.

## Verification

```bash
terraform state list
kubectl get nodes
kubectl get pods -o wide
kubectl get configmap lesson7-django-app-config -o yaml
kubectl get hpa
kubectl describe hpa lesson7-django-app
kubectl get svc lesson7-django-app -o wide
helm list
```

Take screenshots or capture terminal outputs for your mentor *before* removing resources. With the demo PostgreSQL, `/admin/login/` should render once the migration Job succeeds, but its data is ephemeral. The Kubernetes Service type LoadBalancer may create a Classic Load Balancer with the built-in AWS cloud provider controller; production EKS clusters should use AWS Load Balancer Controller or EKS Auto Mode for NLB.

## Cleanup (do not leave EKS running)

1. Remove the Helm release **before** deleting the cluster, so Kubernetes can delete the AWS load balancer:

```bash
helm uninstall django
kubectl get svc
aws eks delete-addon --cluster-name lesson-7-eks --addon-name metrics-server --region us-west-2 --profile terraform-lesson-5
```

2. To preserve the state backend while removing the expensive infrastructure, use targeted destruction and verify each plan:

```bash
cd ~/my-microservice-project/lesson-7
terraform destroy -target=module.eks
terraform destroy -target=module.vpc
terraform destroy -target=module.ecr
```

3. **Only after EKS, VPC, LB and ECR are gone**, migrate S3 state back to local. Back it up safely first:

```bash
mkdir -p ~/.terraform-backups && chmod 700 ~/.terraform-backups
terraform state pull > ~/.terraform-backups/lesson-7-final.tfstate
chmod 600 ~/.terraform-backups/lesson-7-final.tfstate
[ ! -f terraform.tfstate ] || mv terraform.tfstate ~/.terraform-backups/lesson-7-old-local.tfstate
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform state list
```

4. Empty versioned S3 with Terraform's `force_destroy=true` only after state migration:

```bash
sed -i 's/force_destroy = false/force_destroy = true/' modules/s3-backend/s3.tf
terraform apply -target=module.s3_backend.aws_s3_bucket.state
terraform destroy -target=module.s3_backend
# Restore deliverable source files; DO NOT run a full apply afterwards:
sed -i 's/force_destroy = true/force_destroy = false/' modules/s3-backend/s3.tf
mv backend.tf.off backend.tf
terraform fmt -recursive
```

5. Confirm no EKS cluster, NAT Gateway, or load balancer remains in the region. **Never** run a full `terraform plan/apply` after targeted cleanup: it would propose recreating deleted infrastructure.

## Submit the lesson

```bash
cd ~/my-microservice-project
git add lesson-7/
git diff --cached --stat
git commit -m "Add EKS Terraform module and Django Helm chart"
git push -u origin lesson-7
# Archive only committed files; includes previous lessons if present in the branch.
git archive --format=zip --output="$HOME/ДЗ7_Щербина_Юрій.zip" HEAD
```

Check `git status`, `unzip -t "$HOME/ДЗ7_Щербина_Юрій.zip"` and supply the GitHub branch URL plus ZIP if your LMS uses the same format as lesson 5.
