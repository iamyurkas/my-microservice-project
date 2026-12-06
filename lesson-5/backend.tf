# Partial backend configuration: supply the bucket name at init time.
# The S3 bucket and DynamoDB table must be created BEFORE initializing this backend.
terraform {
  backend "s3" {
    key            = "lesson-5/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks" # Deprecated upstream, required by the assignment.
    use_lockfile   = true              # Modern native S3 locking as well.
    encrypt        = true
  }
}
