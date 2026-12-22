variable "aws_region" {
  description = "AWS deployment region."
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
  default     = "lesson-db-module"
}

variable "database" {
  description = "Database configuration for the learning environment."

  type = object({
    use_aurora              = optional(bool, false)
    engine                  = optional(string, "postgres")
    engine_version          = optional(string)
    instance_class          = optional(string, "db.t4g.micro")
    multi_az                = optional(bool, false)
    database_name           = optional(string, "appdb")
    master_username         = optional(string, "dbadmin")
    allocated_storage       = optional(number, 20)
    max_allocated_storage   = optional(number, 100)
    storage_type            = optional(string, "gp3")
    backup_retention_period = optional(number, 1)
    deletion_protection     = optional(bool, false)
    skip_final_snapshot     = optional(bool, true)
    apply_immediately       = optional(bool, true)
  })

  default = {}
}

variable "allowed_cidr_blocks" {
  description = "IPv4 CIDRs allowed to connect to the database."
  type        = set(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "Security groups allowed to connect to the database."
  type        = set(string)
  default     = []
}
