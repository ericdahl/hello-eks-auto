provider "kubernetes" {
  config_path = "~/.kube/config" # Adjust path as needed
}

# Namespace
resource "kubernetes_namespace_v1" "loki" {
  metadata {
    name = "loki"
  }
}

# Loki StatefulSet
resource "kubernetes_stateful_set_v1" "loki" {
  metadata {
    name      = "loki"
    namespace = kubernetes_namespace_v1.loki.metadata[0].name
    labels = {
      app     = "loki"
      release = "loki"
    }
  }

  spec {
    replicas     = 1
    service_name = "loki-headless"

    selector {
      match_labels = {
        app     = "loki"
        release = "loki"
      }
    }

    template {
      metadata {
        labels = {
          app     = "loki"
          release = "loki"
        }

        annotations = {
          "prometheus.io/scrape" = "true"
          "prometheus.io/port"   = "3100"
        }
      }

      spec {
        service_account_name = "loki"
        container {
          name  = "loki"
          image = "grafana/loki:3.3.2"

          args = [
            "-config.file=/etc/loki/loki.yaml"
          ]

          port {
            name           = "http-metrics"
            container_port = 3100
            protocol       = "TCP"
          }

          readiness_probe {
            http_get {
              path = "/ready"
              port = "http-metrics"
            }
            initial_delay_seconds = 45
            period_seconds        = 10
            timeout_seconds       = 1
          }

          volume_mount {
            name       = "config"
            mount_path = "/etc/loki"
          }

          volume_mount {
            name       = "storage"
            mount_path = "/data"
          }
        }

        volume {
          name = "config"
          secret {
            secret_name = "loki"
          }
        }

        volume {
          name = "storage"
          empty_dir {}
        }
      }
    }
  }
}
#
# # Loki Service
# resource "kubernetes_service" "loki" {
#   metadata {
#     name      = "loki"
#     namespace = kubernetes_namespace.loki.metadata[0].name
#     labels = {
#       app     = "loki"
#       release = "loki"
#     }
#   }
#
#   spec {
#     selector = {
#       app     = "loki"
#       release = "loki"
#     }
#
#     port {
#       name       = "http-metrics"
#       port       = 3100
#       target_port = "http-metrics"
#     }
#     type = "ClusterIP"
#   }
# }
#
# # Promtail DaemonSet
# resource "kubernetes_daemonset" "promtail" {
#   metadata {
#     name      = "loki-promtail"
#     namespace = kubernetes_namespace.loki.metadata[0].name
#     labels = {
#       app     = "promtail"
#       release = "loki"
#     }
#   }
#
#   spec {
#     selector {
#       match_labels = {
#         app     = "promtail"
#         release = "loki"
#       }
#     }
#
#     template {
#       metadata {
#         labels = {
#           app     = "promtail"
#           release = "loki"
#         }
#       }
#
#       spec {
#         service_account_name = "loki-promtail"
#         container {
#           name  = "promtail"
#           image = "grafana/promtail:2.9.3"
#
#           args = [
#             "-config.file=/etc/promtail/promtail.yaml"
#           ]
#
#           port {
#             name           = "http-metrics"
#             container_port = 3101
#             protocol       = "TCP"
#           }
#
#           volume_mount {
#             name       = "config"
#             mount_path = "/etc/promtail"
#           }
#
#           volume_mount {
#             name       = "pods"
#             mount_path = "/var/log/pods"
#             read_only  = true
#           }
#         }
#
#         volume {
#           name = "config"
#           secret {
#             secret_name = "loki-promtail"
#           }
#         }
#
#         volume {
#           name = "pods"
#           host_path {
#             path = "/var/log/pods"
#           }
#         }
#       }
#     }
#   }
# }