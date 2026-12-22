variable "name" {
  description = "Unique identifier used to name database resources."
  type        = string

  validation {
    condition = (
      can(regex("^[a-z][a-z0-9-]{0,39}$", var.name)) &&
      !endswith(var.name, "-") &&
      !strcontains(var.name, "--")
    )
    error_message = "Name must contain 1-40 lowercase letters, digits or hyphens, start with a letter and contain no consecutive or trailing hyphens."
  }
}

variable "use_aurora" {
  description = "Create an Aurora cluster instead of a standalone RDS instance."
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres or mysql. Aurora engine names are resolved automatically."
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.engine)
    error_message = "Engine must be postgres or mysql."
  }
}

variable "engine_version" {
  description = "Database engine version. Null lets AWS select its default supported version."
  type        = string
  default     = null
}

variable "instance_class" {
  description = "Database instance class supported by the selected engine."
  type        = string
  default     = "db.t4g.medium"
}

variable "multi_az" {
  description = "Enable Multi-AZ for RDS or an additional Aurora reader in another AZ."
  type        = bool
  default     = true
}

variable "vpc_id" {
  description = "ID of the VPC where the database will be deployed."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs spanning at least two Availability Zones."
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "At least two distinct subnet IDs are required."
  }
}

variable "allowed_cidr_blocks" {
  description = "IPv4 CIDR blocks allowed to connect to the database."
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for cidr in var.allowed_cidr_blocks :
      can(cidrnetmask(cidr)) && cidr != "0.0.0.0/0"
    ])
    error_message = "CIDRs must be valid IPv4 ranges. Unrestricted access is prohibited."
  }
}

variable "allowed_security_group_ids" {
  description = "Security group IDs allowed to connect to the database."
  type        = set(string)
  default     = []
}

variable "database_name" {
  description = "Name of the initial database."
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9]{0,62}$", var.database_name))
    error_message = "Database name must start with a letter and contain only letters and digits."
  }
}

variable "master_username" {
  description = "Master database username. Password is managed by AWS Secrets Manager."
  type        = string
  default     = "dbadmin"
}

variable "allocated_storage" {
  description = "Initial storage size in GiB for standalone RDS."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20 && floor(var.allocated_storage) == var.allocated_storage
    error_message = "Allocated storage must be an integer of at least 20 GiB."
  }
}

variable "max_allocated_storage" {
  description = "Maximum storage size for RDS autoscaling. Zero disables autoscaling."
  type        = number
  default     = 100

  validation {
    condition     = var.max_allocated_storage >= 0 && floor(var.max_allocated_storage) == var.max_allocated_storage
    error_message = "Maximum allocated storage must be a non-negative integer."
  }
}

variable "storage_type" {
  description = "Storage type for standalone RDS."
  type        = string
  default     = "gp3"

  validation {
    condition     = contains(["gp2", "gp3"], var.storage_type)
    error_message = "Storage type must be gp2 or gp3."
  }
}

variable "backup_retention_period" {
  description = "Number of days to retain automated backups."
  type        = number
  default     = 7

  validation {
    condition = (
      var.backup_retention_period >= 1 &&
      var.backup_retention_period <= 35 &&
      floor(var.backup_retention_period) == var.backup_retention_period
    )
    error_message = "Backup retention must be an integer between 1 and 35 days."
  }
}

variable "deletion_protection" {
  description = "Protect the database against accidental deletion."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot when deleting the database."
  type        = bool
  default     = false
}

variable "apply_immediately" {
  description = "Apply database modifications immediately instead of during the maintenance window."
  type        = bool
  default     = false
}

variable "auto_minor_version_upgrade" {
  description = "Allow automatic minor database engine upgrades."
  type        = bool
  default     = true
}

variable "kms_key_id" {
  description = "Optional customer-managed KMS key ARN for database storage encryption."
  type        = string
  default     = null
}

variable "db_parameters" {
  description = "Additional or overridden database instance parameters."

  type = map(object({
    value        = string
    apply_method = optional(string, "pending-reboot")
  }))

  default = {}

  validation {
    condition = alltrue([
      for parameter in values(var.db_parameters) :
      contains(["immediate", "pending-reboot"], parameter.apply_method)
    ])
    error_message = "Parameter apply_method must be immediate or pending-reboot."
  }
}

variable "cluster_parameters" {
  description = "Additional or overridden Aurora cluster parameters."

  type = map(object({
    value        = string
    apply_method = optional(string, "pending-reboot")
  }))

  default = {}

  validation {
    condition = alltrue([
      for parameter in values(var.cluster_parameters) :
      contains(["immediate", "pending-reboot"], parameter.apply_method)
    ])
    error_message = "Parameter apply_method must be immediate or pending-reboot."
  }
}

variable "tags" {
  description = "Additional tags applied to database resources."
  type        = map(string)
  default     = {}
}
