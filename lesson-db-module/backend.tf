terraform {
  backend "s3" {
    bucket = "iamyurkas-lesson-db-module-state-943303375326"
    key    = "lesson-db-module/terraform.tfstate"
    region = "us-west-2"

    encrypt      = true
    use_lockfile = true
  }
}
