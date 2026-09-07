terraform {
  required_providers {
    bunnynet = {
      source  = "BunnyWay/bunnynet"
      version = "~> 0.18"
    }

    infisical = {
      source  = "infisical/infisical"
      version = "~> 0.19"
    }
  }
}

provider "infisical" {
  host = var.infisical_url
  auth = {
    universal = {
      client_id     = var.infisical_client_id
      client_secret = var.infisical_client_secret
    }
  }
}

provider "bunnynet" {
  api_key = ephemeral.infisical_secret.bunnynet_api_key.value
}

resource "bunnynet_storage_zone" "raid_replay" {
  name      = "raid-replay"
  region    = "DE"
  type      = "S3"
  zone_tier = "Standard"

  lifecycle {
    prevent_destroy = true
  }
}
