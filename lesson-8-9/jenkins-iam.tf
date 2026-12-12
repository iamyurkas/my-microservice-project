data "aws_caller_identity" "current" {}

# IAM role assumed by Jenkins build agents through EKS Pod Identity
resource "aws_iam_role" "jenkins_ecr" {
  name = "lesson-8-9-jenkins-ecr-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "pods.eks.amazonaws.com"
      }
      Action = [
        "sts:AssumeRole",
        "sts:TagSession"
      ]
    }]
  })
}

# Allow the Jenkins agent to authenticate and push images to ECR
resource "aws_iam_role_policy" "jenkins_ecr" {
  name = "lesson-8-9-jenkins-ecr-push"
  role = aws_iam_role.jenkins_ecr.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:CompleteLayerUpload",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
        Resource = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/lesson-8-9-django"
      }
    ]
  })
}

# Associate the Jenkins agent ServiceAccount with the IAM role
resource "aws_eks_pod_identity_association" "jenkins_ecr" {
  cluster_name    = "lesson-8-9-eks"
  namespace       = "jenkins"
  service_account = "jenkins-agent"
  role_arn        = aws_iam_role.jenkins_ecr.arn

  depends_on = [
    module.eks,
    aws_iam_role_policy.jenkins_ecr
  ]
}
