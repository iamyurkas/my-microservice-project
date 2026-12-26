terraform {
  backend "s3" {
    bucket = "iamyurkas-final-project-state-943303375326"
    key    = "final-project/terraform.tfstate"
    region = "us-west-2"

    encrypt        = true
    use_lockfile   = true
    dynamodb_table = "terraform-final-project-locks"
  }
}
