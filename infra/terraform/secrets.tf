variable "pg_app_username" {
  description = "PostgreSQL application username"
  type        = string
  default     = "clinic_app"
}

variable "pg_app_password" {
  description = "PostgreSQL application password (supplied via TF_VAR_pg_app_password)"
  type        = string
  sensitive   = true
}

variable "s3_access_key" {
  description = "S3 object storage access key for backups"
  type        = string
  sensitive   = true
}

variable "s3_secret_key" {
  description = "S3 object storage secret key for backups"
  type        = string
  sensitive   = true
}

resource "kubernetes_secret" "pg_app_credentials" {
  metadata {
    name      = "clinic-pg-app-secret"
    namespace = kubernetes_namespace.clinic_ns["clinic-db"].metadata[0].name
    labels = {
      project    = "clinic-enterprise"
      managed-by = "terraform"
    }
  }

  type = "kubernetes.io/basic-auth"

  data = {
    username = var.pg_app_username
    password = var.pg_app_password
  }
}

resource "kubernetes_secret" "s3_backup_credentials" {
  metadata {
    name      = "clinic-s3-backup-secret"
    namespace = kubernetes_namespace.clinic_ns["clinic-db"].metadata[0].name
    labels = {
      project    = "clinic-enterprise"
      managed-by = "terraform"
    }
  }

  data = {
    ACCESS_KEY_ID     = var.s3_access_key
    ACCESS_SECRET_KEY = var.s3_secret_key
  }
}
