# Lesson 8–9: Jenkins CI/CD and Argo CD GitOps on AWS EKS

## Overview

This project implements an automated CI/CD pipeline for a Django application using Jenkins, Kaniko, Amazon ECR, Kubernetes, Helm, Terraform, and Argo CD.

Infrastructure is provisioned with Terraform. Jenkins builds and pushes Docker images to Amazon ECR, updates a separate GitOps repository, and Argo CD automatically synchronizes the Kubernetes deployment.

## Architecture

```text
GitHub: my-microservice-project (lesson-8-9)
                   |
                   v
              Jenkins CI
                   |
        Kubernetes Build Agent
           (Git + Kaniko)
                   |
                   v
              Amazon ECR
                   |
         Update image.tag
                   |
                   v
GitHub: lesson-8-9-gitops (main)
                   |
                   v
               Argo CD
                   |
                   v
              Amazon EKS
                   |
              Helm Chart
                   |
           Django + PostgreSQL
                   |
            AWS Load Balancer
```

## Technologies

- Terraform — AWS and Kubernetes infrastructure
- AWS VPC — public/private subnets, NAT and Internet Gateway
- Amazon EKS — managed Kubernetes cluster
- Amazon ECR — Docker image registry
- Jenkins — CI/CD orchestration
- Kaniko — container image builds inside Kubernetes
- EKS Pod Identity — IAM access to ECR without static AWS keys
- Helm — Jenkins, Argo CD and Django deployments
- Argo CD — automated GitOps deployment
- Kubernetes HPA and Metrics Server — CPU-based autoscaling
- Django 5.2 / Python 3.12
- PostgreSQL — demonstration database

## Repositories

Application and infrastructure:
https://github.com/iamyurkas/my-microservice-project

Branch: `lesson-8-9`

GitOps configuration:
https://github.com/iamyurkas/lesson-8-9-gitops

Branch: `main`

The GitOps repository is private.

## Project Structure

```text
lesson-8-9/
├── app/                    # Django application and Dockerfile
├── bootstrap/              # Terraform state backend bootstrap
├── charts/django-app/      # Django Helm chart source
├── ci/                     # GitOps update script and SSH known_hosts
├── modules/
│   ├── argocd/
│   ├── ecr/
│   ├── eks/
│   ├── jenkins/
│   ├── s3-backend/
│   └── vpc/
├── Jenkinsfile
├── argocd.tf
├── backend.tf
├── helm-provider.tf
├── jenkins-iam.tf
├── jenkins.tf
├── kubernetes-storage.tf
├── main.tf
├── metrics-server.tf
├── outputs.tf
├── variables.tf
└── README.md
```

## Infrastructure

AWS region: `us-west-2`

The Terraform configuration includes:

- VPC with three public and three private subnets
- Internet Gateway and NAT Gateway
- EKS cluster with a managed node group
- ECR repository: `lesson-8-9-django`
- S3 remote Terraform state and locking
- IAM roles and EKS Pod Identity
- GP3 Kubernetes StorageClass
- Jenkins installed through the Terraform Helm provider
- Argo CD installed through the Terraform Helm provider
- Metrics Server as an EKS add-on

The Terraform backend is bootstrapped separately.

### Infrastructure Commands

Prerequisites: Terraform, AWS CLI, kubectl, Helm, an AWS profile with appropriate permissions, and access to the EKS cluster.

```bash
cd lesson-8-9
export AWS_PROFILE=terraform-lesson-5

terraform init
terraform validate
terraform plan
terraform apply
```

The backend must exist before initializing the main Terraform configuration. Local values such as `terraform.tfvars` are not committed.

Configure kubectl:

```bash
aws eks update-kubeconfig \
  --region us-west-2 \
  --name lesson-8-9-eks \
  --alias lesson-8-9-eks

kubectl get nodes
helm list -A
```

## Jenkins Pipeline

Jenkins is installed in the `jenkins` namespace.

Pipeline job: `django-kaniko-ecr`

Pipeline configuration:

- Definition: Pipeline script from SCM
- SCM: Git
- Repository: `my-microservice-project`
- Branch: `*/lesson-8-9`
- Script Path: `lesson-8-9/Jenkinsfile`

### Pipeline Stages

1. **Checkout** — fetch application source and determine the Git commit SHA.
2. **GitOps SSH Access Test** — verify access to the private GitOps repository.
3. **Build and Push to ECR** — build the Django image with Kaniko and push it to Amazon ECR.
4. **Update GitOps** — update `image.tag` in the GitOps repository and push to `main`.

Docker images are tagged with the first 12 characters of the Git commit SHA.

The Kubernetes build agent uses the `jenkins-agent` ServiceAccount, associated with an IAM role through EKS Pod Identity.

Jenkins credential `gitops-deploy-key` contains an SSH private key with write access limited to the GitOps repository.

## Argo CD GitOps

Argo CD is installed in the `argocd` namespace.

Application: `django-app`

Configuration:

- Repository: `git@github.com:iamyurkas/lesson-8-9-gitops.git`
- Revision: `main`
- Path: `charts/django-app`
- Destination cluster: `https://kubernetes.default.svc`
- Destination namespace: `django`
- Sync Policy: Automatic
- Prune: Enabled
- Self Heal: Enabled

Argo CD uses a separate read-only SSH Deploy Key.

The Argo CD Application and repository credentials were configured through the web interface.

### Application Secrets

The Django deployment references the Kubernetes Secret:

`lesson-8-9-django-secrets`

Required keys:

- `DJANGO_SECRET_KEY`
- `POSTGRES_PASSWORD`

Secrets are created separately in the `django` namespace and are not committed to Git.

## Verification

### Jenkins

All pipeline stages completed successfully.

The pipeline built and pushed a Django image to ECR and automatically updated the GitOps repository.

### Argo CD

```bash
kubectl get application django-app -n argocd
```

Verified result:

- Sync: `Synced`
- Health: `Healthy`

### Django Deployment

```bash
kubectl get deployments -n django
kubectl get pods -n django
kubectl get svc -n django
```

The Django application was successfully deployed with two replicas.

### End-to-End GitOps Test

A new Django endpoint `/health/` was added and pushed to the application repository.

Jenkins built a new Docker image:

`a9a9d0fa85dd`

Jenkins updated the GitOps repository, and Argo CD automatically deployed the new image.

The endpoint returned:

```json
{"status": "ok", "version": "lesson-8-9-gitops-test"}
```

HTTP status: `200`.

### HPA

Metrics Server was installed as an EKS add-on.

```bash
kubectl top pods -n django
kubectl get hpa -n django
```

CPU metrics were available. The HPA was configured with:

- Minimum replicas: 2
- Maximum replicas: 6
- Target CPU utilization: 70%

## Security and Lab Limitations

- No static AWS access keys are used by the Jenkins build agent.
- Jenkins uses a write-enabled GitHub Deploy Key.
- Argo CD uses a separate read-only GitHub Deploy Key.
- Terraform state, variable files, passwords, and private SSH keys are excluded from Git.
- The Django application uses a public HTTP Load Balancer for demonstration purposes; TLS is not configured.
- PostgreSQL uses ephemeral `emptyDir` storage and is not suitable for production.
- This infrastructure is intended for educational use.

## Cleanup

AWS EKS, EC2, NAT Gateway, load balancers and storage resources can incur ongoing charges.

After completing the assignment, remove the Argo CD-managed application and its load balancer, then destroy the Terraform-managed infrastructure.

```bash
terraform destroy
```

Review the destroy plan before confirming. Preserve or separately remove the bootstrap state backend as appropriate.
