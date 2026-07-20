# Basic example — matches the README Quick Start.
#
# The caller's root module is responsible for configuring the `google` provider (ADC, WIF, or a
# service-account key per our authentication model); this example intentionally omits a
# `provider "google" {}` block for the same reason the module itself omits one.

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}

module "resource_tags" {
 source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

 parent = "projects/casey-prod-governance"
 short_name = "environment"

 tag_values = {
 "prod" = { description = "Production environment" }
 "staging" = { description = "Staging environment" }
 "dev" = { description = "Development environment" }
 }
}

output "id" {
 value = module.resource_tags.id
}

output "namespaced_name" {
 value = module.resource_tags.namespaced_name
}

output "tag_value_ids" {
 value = module.resource_tags.tag_value_ids
}
