ephemeral "infisical_secret" "bunnynet_api_key" {
  name         = "bunnynet-api-key"
  env_slug     = var.environment
  workspace_id = var.infisical_project_id
  folder_path  = "/raid-replay/object-storage"
}

ephemeral "infisical_secret" "object_storage_access_key" {
  name         = "access-key"
  env_slug     = var.environment
  workspace_id = var.infisical_project_id
  folder_path  = "/raid-replay/object-storage"
}

ephemeral "infisical_secret" "object_storage_secret_key" {
  name         = "secret-key"
  env_slug     = var.environment
  workspace_id = var.infisical_project_id
  folder_path  = "/raid-replay/object-storage"
}
