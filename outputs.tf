# No `self_link` output: neither `google_tags_tag_key` nor `google_tags_tag_value` exposes a
# `self_link` attribute in the live provider schema — the same documented deviation already
# established in `terraform-google-kms-keyring`'s SCOPE.md/README. This module's primary_output emits
# `id` only; this is a deliberate, documented deviation from the library's default "id then
# self_link" ordering, not an omission.

output "id" {
 description = "The tag key's Terraform-internal resource id (`tagKeys/{{name}}` format)."
 value = google_tags_tag_key.this.id
}

output "namespaced_name" {
 description = <<-EOT
 The tag key's namespaced name (`{parent}/{short_name}`, e.g.
 `"123456789012/environment"` for an org-scoped key) — the human-readable form. Consumed by
 compositions building a dynamic tag value string (`"$${namespaced_name}/some-value"`) for
 `google_tags_tag_binding`'s dynamic-tag-value usage, per SCOPE.md.
 EOT
 value = google_tags_tag_key.this.namespaced_name
}

output "tag_value_ids" {
 description = <<-EOT
 Map of tag value `short_name` => `google_tags_tag_value.id` (`tagValues/{{name}}` format).
 This is the load-bearing cross-module output — `terraform-google-tag-bindings`' `tag_value`
 variable expects an entry from this map, not the tag key `id` above.
 EOT
 value = { for k, v in google_tags_tag_value.values: k => v.id }
}
