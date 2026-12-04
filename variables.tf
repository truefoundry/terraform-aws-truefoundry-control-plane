##################################################################################
## Generic
##################################################################################
variable "cluster_name" {
  description = "Cluster name"
  type        = string
}

variable "cluster_oidc_issuer_url" {
  description = "The oidc url of the eks cluster"
  type        = string
}

variable "aws_region" {
  description = "EKS Cluster region"
  type        = string
}

variable "aws_account_id" {
  description = "AWS Account ID"
  type        = string
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "AWS Tags common to all the resources created"
}

variable "disable_default_tags" {
  type        = bool
  default     = false
  description = "Disable the TrueFoundry module-injected audit tags (truefoundry-*); only var.tags is applied. Does NOT affect the AWS provider default_tags."
}

##################################################################################
## network
##################################################################################

variable "vpc_id" {
  type        = string
  description = "AWS VPC to deploy Truefoundry rds"
}

##################################################################################
## Database
##################################################################################

variable "truefoundry_db_enabled" {
  type        = bool
  description = "variable to enable/disable truefoundry db creation"
  default     = true
}

variable "truefoundry_db_engine_mode" {
  description = "Database engine mode. 'rds' for standard PostgreSQL, 'aurora' for Aurora PostgreSQL."
  type        = string
  default     = "rds"
  validation {
    condition     = contains(["rds", "aurora"], var.truefoundry_db_engine_mode)
    error_message = "truefoundry_db_engine_mode must be one of: rds, aurora"
  }
}

variable "truefoundry_db_database_name" {
  type        = string
  description = "Name of the database in DB"
  default     = "ctl"
}

variable "truefoundry_db_override_special_characters" {
  type        = string
  description = "Override special characters for the database name"
  default     = "#%&*()-_=+[]{}<>:"
}

variable "truefoundry_db_additional_security_group_ids" {
  type        = list(string)
  description = "Additional security group IDs to add to the database"
  default     = []

  validation {
    condition     = var.truefoundry_db_enabled ? alltrue([for id in var.truefoundry_db_additional_security_group_ids : can(regex("^sg-[0-9a-fA-F]{8,}$", id))]) : true
    error_message = "truefoundry_db_additional_security_group_ids must be a list of valid security group IDs"
  }
}

variable "truefoundry_db_ingress_security_group" {
  type        = string
  description = "SG allowed to connect to the database"
  default     = ""

  validation {
    condition     = var.truefoundry_db_enabled ? var.truefoundry_db_ingress_security_group != "" : true
    error_message = "truefoundry_db_ingress_security_group is required when truefoundry_db_enabled is true"
  }
}

variable "truefoundry_db_ingress_cidr_blocks" {
  type        = list(string)
  description = "CIDR blocks allowed to connect to the database"
  default     = []
}

variable "truefoundry_db_security_group_name_override_enabled" {
  description = "Enable override for the module-created DB security group name."
  type        = bool
  default     = false
}

variable "truefoundry_db_security_group_name_override" {
  description = "Override name for the module-created DB security group when truefoundry_db_security_group_name_override_enabled is true."
  type        = string
  default     = ""

  validation {
    condition     = var.truefoundry_db_security_group_name_override_enabled ? trimspace(var.truefoundry_db_security_group_name_override) != "" : true
    error_message = "truefoundry_db_security_group_name_override must be set when truefoundry_db_security_group_name_override_enabled is true."
  }
}

variable "truefoundry_db_subnet_ids" {
  type        = list(string)
  description = "List of subnets where the RDS database will be deployed"
  default     = []

  validation {
    condition     = var.truefoundry_db_enabled ? length(var.truefoundry_db_subnet_ids) > 0 : true
    error_message = "truefoundry_db_subnet_ids is required when truefoundry_db_enabled is true"
  }
}

variable "truefoundry_db_subnet_group_name_override_enabled" {
  description = "Enable override for the module-created DB subnet group name."
  type        = bool
  default     = false
}

variable "truefoundry_db_subnet_group_name_override" {
  description = "Override name for the module-created DB subnet group when truefoundry_db_subnet_group_name_override_enabled is true."
  type        = string
  default     = ""

  validation {
    condition     = var.truefoundry_db_subnet_group_name_override_enabled ? trimspace(var.truefoundry_db_subnet_group_name_override) != "" : true
    error_message = "truefoundry_db_subnet_group_name_override must be set when truefoundry_db_subnet_group_name_override_enabled is true."
  }
}

variable "truefoundry_db_postgres_parameter_group_parameters" {
  description = "Parameters for the postgres parameter group"
  type = list(object({
    name         = string
    value        = string
    apply_method = optional(string)
  }))
  default = [{
    name  = "rds.force_ssl"
    value = "0"
  }]
}

variable "truefoundry_db_instance_class" {
  type        = string
  description = "Instance class for RDS or Aurora cluster instances. When null, defaults to db.t3.medium (RDS) or db.r6g.large (Aurora) based on truefoundry_db_engine_mode."
  default     = null
  nullable    = true
}

variable "truefoundry_db_instance_count" {
  description = "Number of Aurora cluster instances. Ignored when truefoundry_db_engine_mode = \"rds\"."
  type        = number
  default     = 1
  validation {
    condition     = var.truefoundry_db_instance_count >= 1
    error_message = "truefoundry_db_instance_count must be at least 1"
  }
}

variable "truefoundry_db_publicly_accessible" {
  type        = string
  default     = false
  description = "Make database publicly accessible. Subnets and SG must match"
}

variable "truefoundry_db_backup_retention_period" {
  type        = number
  default     = 14
  description = "Backup retention period for RDS"
}

variable "truefoundry_db_allocated_storage" {
  type        = string
  description = "Storage for RDS. Minimum storage allowed for gp3 volumes is 20GB"
  default     = "20"
}

variable "truefoundry_db_max_allocated_storage" {
  type        = string
  description = "Max allowed storage for RDS when autoscaling is enabled"
  default     = "30"
}

variable "truefoundry_db_storage_type" {
  type        = string
  description = "Storage type for truefoundry db"
  default     = "gp3"
}

variable "truefoundry_db_storage_iops" {
  type        = number
  description = "Provisioned IOPS for the db"
  default     = 0
}

variable "truefoundry_db_skip_final_snapshot" {
  type    = bool
  default = false
}

variable "truefoundry_db_deletion_protection" {
  type    = bool
  default = true
}

variable "truefoundry_db_storage_encrypted" {
  type    = bool
  default = true
}

variable "truefoundry_db_kms_key_arn" {
  description = "ARN of a user-managed KMS key for RDS storage encryption. If null, the AWS-managed aws/rds key is used. Requires truefoundry_db_storage_encrypted = true. Changing this on an existing instance forces replacement."
  type        = string
  default     = null

  validation {
    condition     = var.truefoundry_db_kms_key_arn == null || var.truefoundry_db_storage_encrypted
    error_message = "truefoundry_db_storage_encrypted must be true when truefoundry_db_kms_key_arn is set."
  }
}

variable "truefoundry_db_master_user_secret_kms_key_arn" {
  description = "ARN of a user-managed KMS key to encrypt the RDS master user password secret. If null, the module creates and manages a dedicated KMS key. Only used when manage_master_user_password = true."
  type        = string
  default     = null
}

variable "truefoundry_db_engine_version" {
  default     = "17.9"
  type        = string
  description = "Truefoundry DB Postgres version"
}

variable "truefoundry_db_enable_override" {
  description = "Enable override for truefoundry db name. You must pass truefoundry_db_override_name"
  type        = bool
  default     = false
}

variable "truefoundry_db_override_name" {
  description = "Override name for truefoundry db.This is the name of the RDS resources in AWS . truefoundry_db_enable_override must be set true"
  type        = string
  default     = ""
  validation {
    condition     = length(var.truefoundry_db_override_name) <= 63
    error_message = "Error: DB Instance name is too long."
  }
}

variable "truefoundry_db_instance_identifiers_override_enabled" {
  description = "Enable explicit Aurora instance identifier overrides via truefoundry_db_instance_identifiers_override."
  type        = bool
  default     = false
}

variable "truefoundry_db_instance_identifiers_override" {
  description = "Ordered list of Aurora instance identifiers. Index 0 maps to first instance, index 1 to second, etc."
  type        = list(string)
  default     = []

  validation {
    condition = var.truefoundry_db_instance_identifiers_override_enabled ? (
      length(var.truefoundry_db_instance_identifiers_override) > 0
    ) : true
    error_message = "truefoundry_db_instance_identifiers_override must be non-empty when truefoundry_db_instance_identifiers_override_enabled is true."
  }

  validation {
    condition = alltrue([
      for id in var.truefoundry_db_instance_identifiers_override :
      trimspace(id) != "" && length(id) <= 63
    ])
    error_message = "Each identifier in truefoundry_db_instance_identifiers_override must be non-empty and <= 63 characters."
  }

  validation {
    condition     = length(distinct(var.truefoundry_db_instance_identifiers_override)) == length(var.truefoundry_db_instance_identifiers_override)
    error_message = "Values in truefoundry_db_instance_identifiers_override must be unique."
  }

  validation {
    condition = var.truefoundry_db_instance_identifiers_override_enabled ? (
      length(var.truefoundry_db_instance_identifiers_override) == var.truefoundry_db_instance_count
    ) : true
    error_message = "When truefoundry_db_instance_identifiers_override_enabled is true, provide exactly truefoundry_db_instance_count identifiers."
  }
}

variable "truefoundry_db_enable_insights" {
  description = "Enable insights to truefoundry db"
  type        = bool
  default     = false
}

variable "truefoundry_db_enable_monitoring" {
  description = <<EOT
  Enable enhanced monitoring for the RDS DB instance.

  This will create an IAM role and attach the necessary policies to the DB instance. If you want to use an existing IAM role, set `truefoundry_db_monitoring_role_arn`

  Default collection interval is 5 seconds. Override with `truefoundry_db_monitoring_interval`.

  https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_Monitoring.OS.Enabling.html
  EOT
  type        = bool
  default     = false
}

variable "truefoundry_db_monitoring_interval" {
  description = <<EOT
  The interval, in seconds, between points when Enhanced Monitoring metrics are collected for the DB instance
  EOT
  type        = number
  default     = 5
  validation {
    condition     = contains([1, 5, 10, 15, 30, 60], var.truefoundry_db_monitoring_interval)
    error_message = "Error: valid values for truefoundry_db_monitoring_interval are 1, 5, 10, 15, 30, 60"
  }
}

variable "truefoundry_db_monitoring_role_arn" {
  description = <<EOT
  Existing IAM role ARN for DB monitoring.

  https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_Monitoring.OS.Enabling.html#USER_Monitoring.OS.Enabling.Prerequisites
  EOT
  type        = string
  default     = ""
}

variable "truefoundry_db_allow_major_version_upgrade" {
  description = "Allow major version upgrade. This should be set to true if you want to upgrade the db version"
  type        = bool
  default     = false
}

variable "truefoundry_db_cloudwatch_log_exports" {
  description = "Set of log types to enable for exporting to CloudWatch logs. RDS supports postgresql and upgrade; Aurora PostgreSQL supports postgresql only (upgrade is filtered out automatically)."
  type        = list(string)
  default     = ["postgresql", "upgrade"]
}

variable "truefoundry_db_multiple_az" {
  description = "Enable Multi-az (standby) instances for RDS instances"
  type        = bool
  default     = false
}

variable "truefoundry_db_postgres_parameter_group_enabled" {
  description = "Enable/disable postgres parameter group creation. If set to true, a new postgres parameter group will be created"
  type        = bool
  default     = true
}

variable "truefoundry_db_postgres_parameter_group_override_enabled" {
  description = "Enable override for postgres parameter group. You must pass truefoundry_db_postgres_parameter_group_override_name"
  type        = bool
  default     = false
}

variable "truefoundry_db_postgres_parameter_group_override_name" {
  description = "Override name for postgres parameter group. truefoundry_db_postgres_parameter_group_override_enabled must be set true"
  type        = string
  default     = ""
}

variable "iam_database_authentication_enabled" {
  description = "Enable IAM database authentication"
  type        = bool
  default     = false
}

##################################################################################
## Master user password management
##################################################################################

variable "manage_master_user_password" {
  description = "Enable master user password management. If set to true master user management is done by RDS in secrets manager, if false a random password is generated"
  type        = bool
  default     = false
}

variable "truefoundry_db_master_password_wo" {
  description = "Master password supplied by the caller, for example from an ephemeral Secrets Manager read. Sent write-only, so it is never stored in state, and no random password is generated. Requires truefoundry_db_master_password_wo_version. Conflicts with manage_master_user_password"
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "truefoundry_db_master_password_wo_version" {
  description = "Set together with truefoundry_db_master_password_wo. The password is only sent to RDS when this changes, so increment it after changing the password"
  type        = number
  default     = null
}

variable "manage_master_user_password_rotation" {
  description = "Enable master user password rotation"
  type        = bool
  default     = false
}

variable "master_user_password_rotate_immediately" {
  description = "Rotate master user password immediately"
  type        = bool
  default     = false
}

variable "master_user_password_rotation_automatically_after_days" {
  description = "Rotate master user password automatically after days"
  type        = number
  default     = 90
}

variable "master_user_password_rotation_duration" {
  description = "Master user password rotation duration"
  type        = string
  default     = "3h"
}

##################################################################################
## TrueFoundry S3 bucket
##################################################################################

variable "truefoundry_s3_enabled" {
  type        = bool
  description = "variable to enable/disable truefoundry s3 bucket creation"
  default     = true
}

variable "truefoundry_s3_enable_override" {
  description = "Enable override for s3 bucket name. You must pass truefoundry_s3_override_name"
  type        = bool
  default     = false
}

variable "truefoundry_s3_override_name" {
  description = "Override name for s3 bucket. truefoundry_s3_enable_override must be set true"
  type        = string
  default     = ""

  validation {
    condition     = length(var.truefoundry_s3_override_name) <= 63
    error_message = "Error: Bucket name is too long."
  }
}

variable "truefoundry_artifact_buckets_will_read" {
  description = "A list of bucket IDs mlfoundry will need read access to, in order to show the stored artifacts. It accepts any valid IAM resource, including ARNs with wildcards, so you can do something like arn:aws:s3:::bucket-prefix-*"
  type        = list(string)
  default     = []
}

variable "truefoundry_s3_encryption_algorithm" {
  description = "Algorithm used for encrypting the default bucket."
  type        = string
  default     = "AES256"
}

variable "truefoundry_s3_force_destroy" {
  description = "Force destroy for mlfoundry s3 bucket"
  default     = false
  type        = bool
}

variable "truefoundry_s3_encryption_key_arn" {
  description = "ARN of the key used to encrypt the bucket. Only needed if you set aws:kms as encryption algorithm."
  type        = string
  default     = null
}

variable "truefoundry_s3_attach_cors_policy" {
  description = "Attach CORS policy for the S3 bucket. When false, Terraform will not manage CORS, allowing it to be configured externally."
  type        = bool
  default     = true
}

variable "truefoundry_s3_cors_origins" {
  description = "List of CORS origins for Mlfoundry bucket"
  type        = list(string)
  default     = ["*"]
}

variable "truefoundry_s3_attach_policy" {
  description = "Attach policy for mlfoundry s3 bucket"
  type        = bool
  default     = true
}

variable "truefoundry_s3_attach_deny_insecure_transport_policy" {
  description = "Attach deny insecure transport policy for mlfoundry s3 bucket"
  type        = bool
  default     = true
}

variable "truefoundry_s3_attach_require_latest_tls_policy" {
  description = "Attach require latest TLS policy for mlfoundry s3 bucket"
  type        = bool
  default     = true
}


variable "truefoundry_s3_attach_public_policy" {
  description = "Attach public policy for mlfoundry s3 bucket"
  type        = bool
  default     = true
}

variable "truefoundry_s3_block_public_acls" {
  description = "Block public ACLs for mlfoundry s3 bucket"
  type        = bool
  default     = true
}

variable "truefoundry_s3_block_public_policy" {
  description = "Block public policy for mlfoundry s3 bucket"
  type        = bool
  default     = true
}

variable "truefoundry_s3_ignore_public_acls" {
  description = "Ignore public ACLs for mlfoundry s3 bucket"
  type        = bool
  default     = true
}

variable "truefoundry_s3_restrict_public_buckets" {
  description = "Restrict public buckets for mlfoundry s3 bucket"
  type        = bool
  default     = true
}


variable "blob_storage_extra_tags" {
  description = "Extra tags for the s3 bucket"
  type        = map(string)
  default     = {}
}

##################################################################################
## MLfoundry service account
##################################################################################

variable "mlfoundry_k8s_service_account" {
  description = "The k8s mlfoundry service account name"
  type        = string
  default     = "mlfoundry-server"
}

variable "mlfoundry_k8s_namespace" {
  description = "The k8s mlfoundry namespace"
  type        = string
  default     = "truefoundry"
}

##################################################################################
## Servicefoundry service account
##################################################################################

variable "svcfoundry_k8s_service_account" {
  description = "The k8s svcfoundry service account name"
  type        = string
  default     = "servicefoundry-server"
}

variable "svcfoundry_k8s_namespace" {
  description = "The k8s svcfoundry namespace"
  type        = string
  default     = "truefoundry"
}

##################################################################################
## TFy workflow admin service account
##################################################################################

variable "tfy_workflow_admin_k8s_service_account" {
  description = "The k8s tfy workflow admin service account name"
  type        = string
  default     = "tfy-workflow-admin"
}

variable "tfy_workflow_admin_k8s_namespace" {
  description = "The k8s tfy workflow admin namespace"
  type        = string
  default     = "truefoundry"
}

##################################################################################
## TFY llm-gateway service account
##################################################################################

variable "tfy_llm_gateway_k8s_namespace" {
  description = "Truefoundry k8s llm-gateway service account name"
  type        = string
  default     = "truefoundry"
}


variable "tfy_llm_gateway_k8s_service_account" {
  description = "Truefoundry k8s namespace"
  type        = string
  default     = "tfy-llm-gateway"
}

##################################################################################
## Truefoundry service account
##################################################################################

variable "truefoundry_service_account" {
  description = "Truefoundry k8s service account name"
  type        = string
  default     = "truefoundry"
}


variable "truefoundry_k8s_namespace" {
  description = "Truefoundry k8s namespace"
  type        = string
  default     = "truefoundry"
}


##################################################################################
## IAM role
##################################################################################

variable "truefoundry_iam_role_enabled" {
  default     = true
  type        = bool
  description = "variable to enable/disable truefoundry iam role creation"
}

variable "truefoundry_iam_role_enable_override" {
  default     = false
  type        = bool
  description = "Enable overriding the truefoundry IAM role name. You need to pass truefoundry_iam_role_override_name to pass the role name"
}

variable "truefoundry_iam_role_override_name" {
  default     = ""
  type        = string
  description = "Truefoundry IAM role name"
}

variable "truefoundry_iam_role_permission_boundary_arn" {
  default     = null
  type        = string
  description = "ARN of the permission boundary to attach to the truefoundry IAM role"
}

variable "truefoundry_iam_role_additional_oidc_subjects" {
  default     = []
  type        = list(string)
  description = "List of fully qualifies oidc subjects that can assume the truefoundry IAM role"
}

variable "truefoundry_iam_role_additional_policies_arn" {
  default     = []
  type        = list(string)
  description = "List of ARN of policies that you want to attach to the "
}

variable "truefoundry_iam_role_policy_prefix_override_enabled" {
  default     = false
  type        = bool
  description = "Enable overriding the truefoundry IAM role policy prefix. You need to pass truefoundry_iam_role_policy_prefix_override_name to pass the policy prefix"
}

variable "truefoundry_iam_role_policy_prefix_override_name" {
  default     = ""
  type        = string
  description = "Truefoundry IAM role policy prefix. This is the prefix for the policies that will be attached to the truefoundry IAM role"
}


##################################################################################
## Secondary cluster
##################################################################################

variable "secondary_cluster_oidc_issuer_url" {
  default     = null
  type        = string
  description = "The oidc url of the secondary cluster"
}
