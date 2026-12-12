terraform {
  backend "s3" {
    bucket = "iamyurkas-lesson-8-9-state-943303375326"
    key    = "lesson-8-9/terraform.tfstate"
    region = "us-west-2"

    encrypt        = true
    use_lockfile   = true
    dynamodb_table = "terraform-lesson-8-9-locks"
  }
}
