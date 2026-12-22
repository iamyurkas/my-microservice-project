terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-west-2"

  default_tags {
    tags = {
      Project   = "lesson-db-module"
      ManagedBy = "Terraform"
    }
  }
}

data "aws_caller_identity" "current" {}

module "s3_backend" {
  source = "../modules/s3-backend"

  bucket_name = "iamyurkas-lesson-db-module-state-${data.aws_caller_identity.current.account_id}"
  table_name  = "terraform-lesson-db-module-locks"
}

output "state_bucket_name" {
  value = "iamyurkas-lesson-db-module-state-${data.aws_caller_identity.current.account_id}"
}
