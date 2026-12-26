locals {
  engine = var.use_aurora ? (
    var.engine == "postgres" ? "aurora-postgresql" : "aurora-mysql"
  ) : var.engine

  port = var.engine == "postgres" ? 5432 : 3306

  common_tags = merge(var.tags, {
    ManagedBy = "Terraform"
    Module    = "rds"
  })

  postgres_parameters = {
    max_connections = {
      value        = "100"
      apply_method = "pending-reboot"
    }

    log_statement = {
      value        = "ddl"
      apply_method = "immediate"
    }

    work_mem = {
      value        = "4096"
      apply_method = "immediate"
    }
  }

  mysql_parameters = {
    max_connections = {
      value        = "100"
      apply_method = "immediate"
    }

    slow_query_log = {
      value        = "1"
      apply_method = "immediate"
    }

    log_output = {
      value        = "FILE"
      apply_method = "immediate"
    }
  }

  default_db_parameters = var.engine == "postgres" ? (
    local.postgres_parameters
  ) : local.mysql_parameters

  db_parameters = merge(
    local.default_db_parameters,
    var.db_parameters
  )
}

data "aws_rds_engine_version" "selected" {
  engine  = local.engine
  version = var.engine_version
}

data "aws_subnet" "selected" {
  count = length(var.subnet_ids)
  id    = var.subnet_ids[count.index]
}

resource "aws_db_subnet_group" "this" {
  name        = "${var.name}-subnets"
  description = "Private database subnets for ${var.name}"
  subnet_ids  = var.subnet_ids

  tags = merge(local.common_tags, {
    Name = "${var.name}-subnets"
  })

  lifecycle {
    precondition {
      condition = length(distinct([
        for subnet in data.aws_subnet.selected :
        subnet.availability_zone
      ])) >= 2

      error_message = "Database subnets must span at least two Availability Zones."
    }

    precondition {
      condition = alltrue([
        for subnet in data.aws_subnet.selected :
        subnet.vpc_id == var.vpc_id
      ])

      error_message = "All database subnets must belong to the selected VPC."
    }
  }
}

resource "aws_security_group" "this" {
  name_prefix = "${var.name}-db-"
  description = "Database access for ${var.name}"
  vpc_id      = var.vpc_id

  tags = merge(local.common_tags, {
    Name = "${var.name}-db-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "cidr" {
  for_each = var.allowed_cidr_blocks

  security_group_id = aws_security_group.this.id
  description       = "Database access from approved CIDR"
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = local.port
  to_port           = local.port
}

resource "aws_vpc_security_group_ingress_rule" "security_group" {
  for_each = var.allowed_security_group_ids

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value
  description                  = "Database access from approved security group"
  ip_protocol                  = "tcp"
  from_port                    = local.port
  to_port                      = local.port
}

resource "aws_db_parameter_group" "this" {
  name_prefix = "${var.name}-instance-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  description = "Database instance parameters for ${var.name}"

  dynamic "parameter" {
    for_each = local.db_parameters

    content {
      name         = parameter.key
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name}-instance-parameters"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_rds_cluster_parameter_group" "this" {
  count = var.use_aurora ? 1 : 0

  name_prefix = "${var.name}-cluster-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  description = "Aurora cluster parameters for ${var.name}"

  dynamic "parameter" {
    for_each = var.cluster_parameters

    content {
      name         = parameter.key
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name}-cluster-parameters"
  })

  lifecycle {
    create_before_destroy = true
  }
}
