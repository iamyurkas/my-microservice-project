variable "ecr_name" { type = string }
variable "scan_on_push" {
  type    = bool
  default = true
}
variable "push_principal" {
  description = "IAM principal (user ARN) allowed to push/pull in this lab."
  type        = string
}
