locals {
  project = "iacapp"
  suffix  = "ds" # keeps globally unique names (ACR, DNS label) unique

  names = {
    resource_group      = "rg-${local.project}"
    node_resource_group = "rg-${local.project}-nodes"
    vnet                = "vnet-${local.project}"
    subnet_aks          = "snet-aks"
    nsg_aks             = "nsg-aks"
    aks                 = "aks-${local.project}"
    aks_identity        = "id-${local.project}-aks"
    app_namespace       = local.project
    ci_resource_group   = "rg-${local.project}-ci"
    ci_app_identity     = "id-${local.project}-ci-app"
    public_ip           = "pip-${local.project}"
    flow_log            = "fl-${local.project}"
    logs_resource_group = "rg-${local.project}-logs"
    logs_account        = "st${local.project}flow${local.suffix}"
    acr                 = "cr${local.project}${local.suffix}" # ACR names allow alphanumerics only
    dns_label           = "${local.project}-${local.suffix}"
  }

  tags = {
    project    = local.project
    managed-by = "terraform"
    owner      = "ds"
  }

  network = {
    vnet_cidr       = "10.10.0.0/16"
    subnet_aks_cidr = "10.10.1.0/24"
    pod_cidr        = "10.244.0.0/16" # Azure CNI Overlay
    service_cidr    = "10.0.0.0/16"
    dns_service_ip  = "10.0.0.10"
  }
}
