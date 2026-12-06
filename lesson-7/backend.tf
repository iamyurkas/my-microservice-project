# Bootstrap the S3/DynamoDB resources using a local state FIRST.
# Supply the bucket during migration: terraform init -migrate-state -backend-config="bucket=..."
terraform {
  backend "s3" {
    key            = "lesson-7/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-lesson-7-locks" # Assignment requirement; deprecated by Terraform.
    use_lockfile   = true                       # Modern native S3 locking.
    encrypt        = true
  }
}
