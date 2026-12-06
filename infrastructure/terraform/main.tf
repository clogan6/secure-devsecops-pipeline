terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "example" {
  filename = "${path.module}/example.txt"
  content  = var.file_content
}

locals {
  file_location = path.root

  example_files = {
    aspirant = {
      file_name    = "aspirant.txt"
      file_content = "My own creation!"
    }
    development = {
      file_name    = "development.txt"
      file_content = "Development environment"
    }
    production = {
      file_name    = "production.txt"
      file_content = "Production environment"
    }
  }
}

module "example_file" {
  for_each = local.example_files

  source        = "./modules/example_file"
  file_name     = each.value.file_name
  file_content  = each.value.file_content
  file_location = local.file_location
}
