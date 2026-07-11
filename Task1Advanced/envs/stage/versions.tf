terraform {
  required_version = ">= 1.6.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.213.0"
    }
  }
}

provider "yandex" {
  # Credentials and folder identifiers are read from:
  # YC_TOKEN, YC_CLOUD_ID and YC_FOLDER_ID.
}