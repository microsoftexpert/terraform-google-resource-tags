# A tag key or tag value that is actively referenced by an IAM conditional binding, an org policy,
# or a `google_tags_tag_binding` cannot be deleted while still referenced — this is an
# apply-time-only failure this plan-only library cannot catch at `plan`. See the deletion_policy
# note in variables.tf for how this module's own `deletion_policy` default relates to (but does
# not replace) that API-level guarantee.
resource "google_tags_tag_key" "this" {
 parent = var.parent
 short_name = var.short_name

 description = var.description
 purpose = var.purpose
 purpose_data = var.purpose_data
 allowed_values_regex = var.allowed_values_regex
 deletion_policy = var.deletion_policy

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}

# google_tags_tag_value.parent expects the parent tag key's `id` in `tagKeys/{{name}}` format —
# cross-referenced via google_tags_tag_key.this.id, never a hand-built string. Tag values have no
# independent lifecycle meaning without a parent tag key; renaming a for_each key (short_name)
# destroys and recreates the value under a new id (see variables.tf).
resource "google_tags_tag_value" "values" {
 for_each = var.tag_values

 parent = google_tags_tag_key.this.id
 short_name = each.key

 description = try(each.value.description, null)
 deletion_policy = each.value.deletion_policy

 dynamic "timeouts" {
 for_each = each.value.timeouts != null ? [each.value.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
