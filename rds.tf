resource "random_password" "truefoundry_db_password" {
  count            = var.truefoundry_db_enabled && !var.manage_master_user_password && var.truefoundry_db_master_password_wo_version == null ? 1 : 0
  length           = 24
  special          = true
  override_special = var.truefoundry_db_override_special_characters
}

resource "aws_db_subnet_group" "rds" {
  count      = var.truefoundry_db_enabled ? 1 : 0
  name       = var.truefoundry_db_subnet_group_name_override_enabled ? var.truefoundry_db_subnet_group_name_override : "${local.truefoundry_db_unique_name}-rds"
  subnet_ids = var.truefoundry_db_subnet_ids
  tags       = local.tags
}

resource "aws_security_group" "rds" {
  count  = var.truefoundry_db_enabled ? 1 : 0
  name   = var.truefoundry_db_security_group_name_override_enabled ? var.truefoundry_db_security_group_name_override : "${local.truefoundry_db_unique_name}-rds"
  vpc_id = var.vpc_id
  tags   = local.tags

  ingress {
    from_port       = local.truefoundry_db_port
    to_port         = local.truefoundry_db_port
    protocol        = "tcp"
    security_groups = var.truefoundry_db_ingress_security_group != "" ? [var.truefoundry_db_ingress_security_group] : []
    cidr_blocks     = var.truefoundry_db_ingress_cidr_blocks != "" ? var.truefoundry_db_ingress_cidr_blocks : []
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_security_group" "rds-public" {
  count  = var.truefoundry_db_enabled ? var.truefoundry_db_publicly_accessible ? 1 : 0 : 0
  name   = "${local.truefoundry_db_unique_name}-rds-public"
  vpc_id = var.vpc_id
  tags   = local.tags

  ingress {
    from_port   = local.truefoundry_db_port
    to_port     = local.truefoundry_db_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_instance" "truefoundry_db" {
  count                                 = local.rds_enabled ? 1 : 0
  tags                                  = local.tags
  engine                                = "postgres"
  engine_version                        = var.truefoundry_db_engine_version
  multi_az                              = var.truefoundry_db_multiple_az
  allocated_storage                     = var.truefoundry_db_allocated_storage
  max_allocated_storage                 = var.truefoundry_db_max_allocated_storage
  port                                  = local.truefoundry_db_port
  db_subnet_group_name                  = local.truefoundry_db_subnet_group_name
  vpc_security_group_ids                = concat([aws_security_group.rds[0].id], aws_security_group.rds-public[*].id, var.truefoundry_db_additional_security_group_ids)
  username                              = local.truefoundry_db_master_username
  identifier                            = var.truefoundry_db_enable_override ? var.truefoundry_db_override_name : null
  identifier_prefix                     = var.truefoundry_db_enable_override ? null : local.truefoundry_db_unique_name
  db_name                               = var.truefoundry_db_database_name
  skip_final_snapshot                   = var.truefoundry_db_skip_final_snapshot
  password                              = var.manage_master_user_password || var.truefoundry_db_master_password_wo_version != null ? null : random_password.truefoundry_db_password[0].result
  password_wo                           = var.truefoundry_db_master_password_wo
  password_wo_version                   = var.truefoundry_db_master_password_wo_version
  manage_master_user_password           = var.manage_master_user_password ? true : null
  master_user_secret_kms_key_id         = local.truefoundry_db_master_user_secret_kms_key_arn
  kms_key_id                            = var.truefoundry_db_kms_key_arn
  final_snapshot_identifier             = var.truefoundry_db_skip_final_snapshot ? null : "${var.truefoundry_db_database_name}-${formatdate("DD-MM-YYYY-hh-mm-ss", timestamp())}"
  backup_retention_period               = var.truefoundry_db_backup_retention_period
  instance_class                        = local.truefoundry_db_instance_class
  performance_insights_enabled          = var.truefoundry_db_enable_insights
  performance_insights_retention_period = var.truefoundry_db_enable_insights ? 31 : 0
  monitoring_interval                   = local.truefoundry_db_monitoring_interval
  monitoring_role_arn                   = local.truefoundry_db_monitoring_role_arn
  publicly_accessible                   = var.truefoundry_db_publicly_accessible
  deletion_protection                   = var.truefoundry_db_deletion_protection
  iam_database_authentication_enabled   = var.iam_database_authentication_enabled
  apply_immediately                     = true
  allow_major_version_upgrade           = var.truefoundry_db_allow_major_version_upgrade
  storage_encrypted                     = var.truefoundry_db_storage_encrypted
  enabled_cloudwatch_logs_exports       = var.truefoundry_db_cloudwatch_log_exports
  storage_type                          = var.truefoundry_db_storage_type
  iops                                  = var.truefoundry_db_storage_iops == 0 ? null : var.truefoundry_db_storage_iops
  parameter_group_name                  = var.truefoundry_db_postgres_parameter_group_enabled ? aws_db_parameter_group.truefoundry_db_parameter_group[0].name : var.truefoundry_db_postgres_parameter_group_override_name
  lifecycle {
    ignore_changes = [
      identifier,
      final_snapshot_identifier
    ]
  }
}

resource "aws_db_parameter_group" "truefoundry_db_parameter_group" {
  count  = local.rds_enabled && var.truefoundry_db_postgres_parameter_group_enabled ? 1 : 0
  name   = var.truefoundry_db_postgres_parameter_group_override_enabled ? var.truefoundry_db_postgres_parameter_group_override_name : "${local.truefoundry_db_unique_name}-rds-pg"
  family = local.postgres_parameter_group_family
  tags   = local.tags

  dynamic "parameter" {
    for_each = var.truefoundry_db_postgres_parameter_group_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }
}

resource "aws_secretsmanager_secret_rotation" "turefoundry_db_secret_rotation" {
  count              = local.rds_enabled ? var.manage_master_user_password ? var.manage_master_user_password_rotation ? 1 : 0 : 0 : 0
  secret_id          = aws_db_instance.truefoundry_db[0].master_user_secret[0].secret_arn
  rotate_immediately = var.master_user_password_rotate_immediately
  rotation_rules {
    automatically_after_days = var.master_user_password_rotation_automatically_after_days
    duration                 = var.master_user_password_rotation_duration
  }
}

moved {
  from = aws_db_parameter_group.truefoundry_db_parameter_group
  to   = aws_db_parameter_group.truefoundry_db_parameter_group[0]
}