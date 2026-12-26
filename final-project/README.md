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

AWS deployment and end-to-end CI/CD verification will be
documented after the integration testing stage.

## Cleanup

AWS resources must be destroyed after testing.
The main infrastructure must be removed before the Terraform
backend and its IAM permissions.
