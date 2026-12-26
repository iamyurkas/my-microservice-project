# Final DevOps Project — AWS Infrastructure

Final project for the DevOps CI/CD course.

## Technologies

- AWS VPC, EC2, IAM, EKS, ECR and RDS
- Terraform with S3 and DynamoDB backend
- Kubernetes and Helm
- Jenkins and Kaniko
- Argo CD
- Prometheus and Grafana
- Django and PostgreSQL

## Architecture

Jenkins retrieves application source code from GitHub, runs
automated tests, builds a container image and pushes it to Amazon ECR.

Jenkins updates the Helm chart in the GitOps branch.
Argo CD detects the changes and deploys the application to Amazon EKS.

Django connects to Amazon RDS through private VPC subnets.
Prometheus and Grafana provide Kubernetes monitoring.
Metrics Server supplies resource metrics for horizontal pod autoscaling.

## Repository branches

- final-project: application and infrastructure source code
- final-gitops: desired application deployment state

## Terraform modules

| Module | Purpose |
|---|---|
| s3-backend | Terraform remote state and locking |
| vpc | VPC, subnets, routing and NAT Gateway |
| ecr | Container registry |
| eks | Kubernetes cluster and managed node group |
| rds | Reusable RDS and Aurora database module |
| jenkins | Helm-based Jenkins installation |
| argo_cd | Argo CD and GitOps applications |
| monitoring | Prometheus and Grafana |

## Local application testing

    cp Django/.env.example Django/.env
    docker compose -f Django/docker-compose.yaml up -d --build
    curl http://localhost:8000/health/
    curl http://localhost:8000/ready/

Run automated tests:

    docker compose -f Django/docker-compose.yaml run --rm --no-deps web python manage.py test config

Stop the local application:

    docker compose -f Django/docker-compose.yaml down

## Security

- Private EKS worker nodes and RDS database
- Restricted public access to the Kubernetes API
- IAM roles and EKS Pod Identity
- Encrypted Terraform state and EBS storage
- ECR image scanning
- Database credentials managed by AWS Secrets Manager
- Kubernetes Secrets excluded from the Git repository

## Validation

- Terraform configuration validation
- Helm lint and template validation
- Local Docker image build
- Django health and database readiness checks
- Three automated Django unit tests

AWS deployment and end-to-end CI/CD verification completed successfully on 26 December 2026.

## Cleanup

AWS resources must be destroyed after testing.
The main infrastructure must be removed before the Terraform
backend and its IAM permissions.

## Prerequisites

- AWS account and configured AWS CLI profiles
- Terraform
- AWS CLI v2
- kubectl
- Helm
- Docker and Docker Compose
- Python 3
- Git and GitHub CLI

The project was deployed in us-west-2 using Kubernetes 1.36.

The configuration is tailored to the author's AWS account,
GitHub repository and resource names. Adjust these settings
before deploying it in another account.

## Deployment instructions

### 1. Configure IAM and Terraform backend

Use an administrator profile to provision the deployment policies:

    AWS_PROFILE=default terraform -chdir=bootstrap/iam init
    AWS_PROFILE=default terraform -chdir=bootstrap/iam apply

Switch to the deployment user:

    export AWS_PROFILE=terraform-lesson-5
    export AWS_REGION=us-west-2

Create the remote state infrastructure:

    terraform -chdir=bootstrap init
    terraform -chdir=bootstrap apply

The backend uses S3 versioning, encryption, native S3 locking
and DynamoDB locking. DynamoDB locking is deprecated in Terraform
but is retained to meet the course requirements.

### 2. Configure and deploy AWS infrastructure

Copy terraform.tfvars.example to terraform.tfvars.
Replace the example public IPv4 CIDR with your current public
IPv4 address followed by /32.

    terraform init -reconfigure
    terraform validate

Create the AWS infrastructure first because the Kubernetes and
Helm providers require an existing EKS cluster:

    terraform apply \
      -target=module.vpc \
      -target=module.ecr \
      -target=module.eks \
      -target=module.rds \
      -target=aws_vpc_security_group_ingress_rule.rds_from_eks \
      -target=aws_eks_addon.metrics_server \
      -target=aws_eks_pod_identity_association.jenkins_ecr

Configure Kubernetes access:

    aws eks update-kubeconfig \
      --region us-west-2 \
      --name final-project-eks \
      --alias final-project-eks

    kubectl get nodes
    kubectl get pods -n kube-system

### 3. Configure database access

Grant permission to read the specific RDS-managed secret:

    SECRET_ARN=$(terraform output -raw database_master_user_secret_arn)

    AWS_PROFILE=default terraform -chdir=bootstrap/iam apply \
      -var="database_secret_arn=${SECRET_ARN}"

### 4. Install Kubernetes services

Install Jenkins, Argo CD, Prometheus and Grafana without
deploying Django until the first container image is available:

    terraform apply -var="deploy_application=false"

Create the application secret:

    python3 ci/create_django_secret.py

### 5. Configure Jenkins CI/CD

Create a GitHub SSH deploy key with write access to the
project repository. Store the private key outside Git.

    ssh-keygen -t ed25519 \
      -C "final-project-jenkins-gitops" \
      -f ~/.ssh/final-project-gitops -N ""

    gh repo deploy-key add ~/.ssh/final-project-gitops.pub \
      --repo iamyurkas/my-microservice-project \
      --title "final-project-jenkins-gitops" \
      --allow-write

Reuse the existing key if already configured.

Ensure that both final-project and final-gitops branches
exist in the repository.

In a separate terminal, start port forwarding:

    kubectl port-forward svc/jenkins 8080:8080 -n jenkins

Configure Jenkins credentials and the pipeline through its API:

    python3 ci/configure_jenkins.py --build

The pipeline performs:

1. Source checkout
2. Django system checks and unit tests
3. GitOps SSH access verification
4. Kaniko image build and ECR push
5. GitOps Helm chart update

Subsequent source changes trigger Jenkins through SCM polling.

### 6. Deploy Django through Argo CD

After the first Jenkins build succeeds:

    terraform apply

    kubectl get applications -n argocd
    kubectl get all -n django
    kubectl get hpa -n django

Argo CD automatically synchronizes the application with the
final-gitops branch.

## Service access

All application services use ClusterIP and local port forwarding.

| Service | Command | Local URL |
|---|---|---|
| Jenkins | kubectl port-forward svc/jenkins 8080:8080 -n jenkins | http://localhost:8080 |
| Argo CD | kubectl port-forward svc/argocd-server 8081:443 -n argocd | https://localhost:8081 |
| Grafana | kubectl port-forward svc/grafana 3000:80 -n monitoring | http://localhost:3000 |
| Prometheus | kubectl port-forward svc/monitoring-prometheus 9090:9090 -n monitoring | http://localhost:9090 |
| Django | kubectl port-forward svc/django-django-app 8002:80 -n django | http://localhost:8002 |

Application endpoints:

    curl http://localhost:8002/health/
    curl http://localhost:8002/ready/

The readiness endpoint executes SELECT 1 against Amazon RDS.

## Deployment verification results

Testing date: 26 December 2026.

| Check | Result |
|---|---|
| Terraform validation | Passed |
| Helm validation | Passed |
| Local Docker Compose deployment | Passed |
| Django unit tests | 3 passed |
| EKS worker nodes | 2 Ready |
| Jenkins | Running |
| Argo CD | Synced and Healthy |
| Prometheus | Metrics available |
| Grafana | Running |
| Persistent volumes | 3 Bound |
| RDS PostgreSQL | 18.3, connection successful |
| Django v1 | Successfully deployed |
| Django v2 | Automatically deployed |
| HPA load test | Scaled from 2 to 4 to 6 replicas |
| Final Terraform plan | No changes |
| AWS resource cleanup | Completed |

### CI/CD verification

The initial application version was deployed using the ECR
image tag fb51be70a46d.

A source code change triggered a second Jenkins build, which
published image tag 9d1be60a3c5e.

Argo CD synchronized the updated GitOps branch and deployed
Django v2 without a manual application deployment.

### Autoscaling verification

The Django HPA was configured with:

- Minimum replicas: 2
- Maximum replicas: 6
- CPU utilization target: 70%

During the load test, observed CPU utilization reached
132–151% of the configured CPU request.

Kubernetes automatically scaled the deployment from two
to four and then six replicas.

This test verifies horizontal pod autoscaling, not automatic
EC2 node scaling.

### Monitoring verification

Prometheus queries confirmed:

- Two Kubernetes worker nodes
- Two available Django replicas under normal load

Grafana was available through port forwarding.

## Evidence

The evidence/ directory contains CLI output and JSON responses
from the actual deployment, including infrastructure status,
application health, database connectivity, GitOps history,
Prometheus metrics, autoscaling events and resource cleanup.

## Resource cleanup procedure

First remove the Kubernetes Helm releases:

    terraform destroy \
      -target=module.argocd \
      -target=module.jenkins \
      -target=module.monitoring

If monitoring uninstall times out, verify its status and
complete the uninstall with Helm:

    helm uninstall monitoring -n monitoring \
      --no-hooks --wait=false --timeout 90s \
      --ignore-not-found

Remove the application namespaces:

    kubectl delete namespace django jenkins argocd monitoring \
      --ignore-not-found --wait=false

Check that persistent volumes have been removed before
destroying EKS:

    kubectl get pvc -A
    kubectl get pv

Destroy the remaining infrastructure:

    terraform destroy
    terraform state list

Only after confirming that the main Terraform state is empty,
remove the versioned state objects and backend infrastructure:

    python3 ci/empty_state_bucket.py
    terraform -chdir=bootstrap destroy

Finally, remove the project-specific IAM policies:

    AWS_PROFILE=default terraform -chdir=bootstrap/iam destroy

The main infrastructure, S3 bucket, DynamoDB table and
project-specific IAM policies were successfully removed.
The three application EBS volumes were also verified as deleted.

## Educational environment limitations

This project is designed as a temporary learning environment.

It uses a single NAT Gateway, single-AZ RDS, inherited AWS
deployment permissions and RDS-managed master credentials.
Production deployments should use more restrictive IAM policies,
dedicated application database users, automatic secret rotation,
certificate verification and stronger high-availability settings.

No actual credentials, private keys or Terraform state files
are stored in the Git repository.
