resource "aws_rds_cluster" "this" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier = var.name
  engine             = local.engine
  engine_version     = data.aws_rds_engine_version.selected.version
  engine_mode        = "provisioned"

  database_name               = var.database_name
  master_username             = var.master_username
  manage_master_user_password = true
  port                        = local.port

  storage_encrypted = true
  kms_key_id        = var.kms_key_id

  db_subnet_group_name            = aws_db_subnet_group.this.name
  vpc_security_group_ids          = [aws_security_group.this.id]
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.this[0].name

  backup_retention_period  = var.backup_retention_period
  copy_tags_to_snapshot    = true
  delete_automated_backups = true

  deletion_protection = var.deletion_protection
  skip_final_snapshot = var.skip_final_snapshot

  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name}-final"

  apply_immediately = var.apply_immediately

  enabled_cloudwatch_logs_exports = var.engine == "postgres" ? [
    "postgresql"
    ] : [
    "error",
    "slowquery"
  ]

  tags = merge(local.common_tags, {
    Name = var.name
    Type = "Aurora"
  })
}

resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier         = "${var.name}-writer"
  cluster_identifier = aws_rds_cluster.this[0].id

  engine         = aws_rds_cluster.this[0].engine
  engine_version = aws_rds_cluster.this[0].engine_version
  instance_class = var.instance_class

  availability_zone = data.aws_subnet.selected[0].availability_zone

  db_subnet_group_name    = aws_db_subnet_group.this.name
  db_parameter_group_name = aws_db_parameter_group.this.name

  publicly_accessible        = false
  apply_immediately          = var.apply_immediately
  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  promotion_tier             = 0

  tags = merge(local.common_tags, {
    Name = "${var.name}-writer"
    Role = "writer"
  })
}

resource "aws_rds_cluster_instance" "reader" {
  count = var.use_aurora && var.multi_az ? 1 : 0

  identifier         = "${var.name}-reader"
  cluster_identifier = aws_rds_cluster.this[0].id

  engine         = aws_rds_cluster.this[0].engine
  engine_version = aws_rds_cluster.this[0].engine_version
  instance_class = var.instance_class

  availability_zone = [
    for subnet in data.aws_subnet.selected :
    subnet.availability_zone
    if subnet.availability_zone != data.aws_subnet.selected[0].availability_zone
  ][0]

  db_subnet_group_name    = aws_db_subnet_group.this.name
  db_parameter_group_name = aws_db_parameter_group.this.name

  publicly_accessible        = false
  apply_immediately          = var.apply_immediately
  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  promotion_tier             = 1

  depends_on = [aws_rds_cluster_instance.writer]

  tags = merge(local.common_tags, {
    Name = "${var.name}-reader"
    Role = "reader"
  })
}
