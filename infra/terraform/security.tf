# Least-privilege ServiceAccounts (no auto-mounted K8s API tokens)
resource "kubernetes_service_account" "clinic_api_sa" {
  metadata {
    name      = "clinic-api-sa"
    namespace = kubernetes_namespace.clinic_ns["clinic-app"].metadata[0].name
    labels = {
      project    = "clinic-enterprise"
      managed-by = "terraform"
    }
  }
  automount_service_account_token = false
}

resource "kubernetes_service_account" "clinic_cdc_sa" {
  metadata {
    name      = "clinic-cdc-sa"
    namespace = kubernetes_namespace.clinic_ns["clinic-cdc"].metadata[0].name
    labels = {
      project    = "clinic-enterprise"
      managed-by = "terraform"
    }
  }
  automount_service_account_token = false
}

# Zero-Trust Default-Deny Ingress on clinic-db
resource "kubernetes_network_policy" "db_default_deny" {
  metadata {
    name      = "default-deny-ingress"
    namespace = kubernetes_namespace.clinic_ns["clinic-db"].metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]
  }
}

# Explicit Allowlist for PostgreSQL (5432) and CNPG Prometheus Metrics (9187)
resource "kubernetes_network_policy" "db_allow_authorized" {
  metadata {
    name      = "allow-authorized-db-clients"
    namespace = kubernetes_namespace.clinic_ns["clinic-db"].metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]

    ingress {
      ports {
        port     = "5432"
        protocol = "TCP"
      }
      from {
        namespace_selector {
          match_labels = {
            tier = "clinic-db"
          }
        }
      }
      from {
        namespace_selector {
          match_labels = {
            tier = "clinic-app"
          }
        }
      }
      from {
        namespace_selector {
          match_labels = {
            tier = "clinic-cdc"
          }
        }
      }
    }

    ingress {
      ports {
        port     = "9187"
        protocol = "TCP"
      }
      from {
        namespace_selector {
          match_labels = {
            tier = "clinic-obs"
          }
        }
      }
    }
  }
}

# Allow CloudNativePG Operator (cnpg-system) to reach instance manager on port 8000
resource "kubernetes_network_policy" "db_allow_cnpg_operator" {
  metadata {
    name      = "allow-cnpg-operator"
    namespace = kubernetes_namespace.clinic_ns["clinic-db"].metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]

    ingress {
      ports {
        port     = "8000"
        protocol = "TCP"
      }
      from {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "cnpg-system"
          }
        }
      }
    }
  }
}
