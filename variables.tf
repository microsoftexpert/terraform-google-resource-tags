# Universal-tail `labels` note (Rule 6 escape clause, precedent: terraform-google-kms-keyring):
# Neither `google_tags_tag_key` nor `google_tags_tag_value` exposes a `labels` argument in the
# live provider schema (confirmed via the schema-JSON fallback against the actually-resolved
# `hashicorp/google ~> 7.0` install — the only arguments on the key are `parent`, `short_name`,
# `description`, `purpose`, `purpose_data`, `allowed_values_regex`, `deletion_policy`; the only
# arguments on the value are `parent`, `short_name`, `description`, `deletion_policy`). This module
# therefore declares no `labels` variable at all rather than a dead input with no home on either
# resource.
#
# `deletion_policy` default decision (house Secure-by-default table extension — this suite has no
# pre-existing Resource Manager tags row):
# Both resources default to `deletion_policy = "PREVENT"` here, at first glance mirroring the
# `terraform-google-kms-keyring` crypto key precedent, but for a materially different reason. A Cloud KMS
# crypto key's own destroy semantics are genuinely data-destructive (disabling the key schedules
# irreversible destruction of previously-encrypted data) even when nothing currently references it.
# A Resource Manager tag key/value is different: the GCP API itself already refuses to delete a
# tag key/value that is actively referenced by an IAM conditional binding, an org policy, or a
# `google_tags_tag_binding` (see main.tf comment) — so an *actively used* tag is already protected
# without this module's help. `PREVENT` is still the safer default here for a distinct reason: a
# tag key/value that is NOT currently referenced (e.g. one a caller is about to wire into
# `terraform-google-tag-bindings` or `terraform-google-folder.tags` in the same or a follow-up apply, or one
# whose `for_each` key was accidentally dropped from `var.tag_values`) would otherwise destroy and
# recreate cleanly at the API level — but every downstream reference to its `id` (a
# `tagValues/{{name}}`-format string baked into another module's state) breaks the moment the
# underlying resource is replaced, since a new tag value gets a new generated id. `PREVENT` guards
# taxonomy-id stability for a governance primitive other modules reference by id, not data loss.
# Opt out per tag key (`deletion_policy`) or per tag value entry (`tag_values["<short_name>"].deletion_policy`)
# by setting `"DELETE"` (restores the provider's own default destroy semantics) or `"ABANDON"`.

variable "parent" {
 description = <<-EOT
 The resource name of the parent this tag key is scoped under
 (`google_tags_tag_key.this.parent`). Must be one of:

 "organizations/{org_id}" # e.g. "organizations/123456789012"
 "projects/{project_id_or_number}" # e.g. "projects/casey-prod-governance"

 **Folder-scoped tag keys are NOT supported** — confirmed against the live
 `hashicorp/google ~> 7.0` schema/docs; a composition that supplies a `folders/{folder_id}`
 value here plans successfully (this is a plain string argument) but is rejected only at
 `apply` as an API-level error, invisible to `terraform validate`/`plan`.

 **Force-new and "Input only"**: the provider docs mark this field explicitly `Input only` — a
 tag key can never be re-parented in place. Changing `parent` destroys and recreates the tag
 key (and, transitively, every `google_tags_tag_value` child in `var.tag_values`, since each
 value's own `parent` is this key's `id`).

 Sourced from the composing root module, not invented or derived by this module — this is a
 caller-supplied resource name literal, never a sibling module's output (no other module in
 this catalog creates organizations or is the authoritative source of a project resource name).
 EOT
 type = string

 validation {
 condition = can(regex("^(organizations/[0-9]+|projects/[a-z][a-z0-9-]{4,28}[a-z0-9]|projects/[0-9]+)$", var.parent))
 error_message = "parent: must be of the form \"organizations/{org_id}\" (numeric) or \"projects/{project_id_or_number}\" (a valid GCP project id or a numeric project number) — folder-scoped tag keys (\"folders/{folder_id}\") are not supported by google_tags_tag_key."
 }
}

variable "short_name" {
 description = <<-EOT
 The tag key's short name (`google_tags_tag_key.this.short_name`) — the human-readable part of
 the key, e.g. `"environment"` for a key whose values are `prod`/`staging`/`dev`. Must be
 unique among sibling tag keys within the same `parent` namespace.

 **Force-new and "Input only"**: like `parent`, the provider docs mark this `Input only` —
 renaming a tag key's `short_name` destroys and recreates it (and every child tag value).

 Format (per the live schema): 1-256 characters; must not contain single quotes (`'`), double
 quotes (`"`), backslashes (`\`), or forward slashes (`/`) — every other UTF-8 character is
 permitted.
 EOT
 type = string

 validation {
 condition = length(var.short_name) >= 1 && length(var.short_name) <= 256 && !can(regex("['\"\\\\/]", var.short_name))
 error_message = "short_name: must be 1-256 characters and must not contain single quotes ('), double quotes (\"), backslashes (\\), or forward slashes (/), per the TagKey short_name format."
 }
}

variable "description" {
 description = <<-EOT
 User-assigned description of the tag key (`google_tags_tag_key.this.description`). Must not
 exceed 256 characters. Optional — omit for no description.
 EOT
 type = string
 default = null

 validation {
 condition = var.description == null || length(var.description) <= 256
 error_message = "description: must not exceed 256 characters (TagKey description format)."
 }
}

variable "purpose" {
 description = <<-EOT
 Optional policy-engine purpose for this tag key (`google_tags_tag_key.this.purpose`) — one of
 `"GCE_FIREWALL"` or `"DATA_GOVERNANCE"`, or `null` (unset, the default) for a tag key used only
 for informational/cost-governance taxonomy with no policy-engine integration.

 **Effectively permanent once set**: the provider docs state "a purpose cannot be changed once
 set." Verify current provider behavior (in-place rejection vs. force-new) for your specific
 combination before assuming either — this library's plan-only posture cannot distinguish the
 two ahead of `apply`.

 When set to `"GCE_FIREWALL"`, `purpose_data` is expected in the form
 `{ network = "<project-name>/<vpc-name>" }` (see `purpose_data` below).
 EOT
 type = string
 default = null

 validation {
 condition = var.purpose == null || contains(["GCE_FIREWALL", "DATA_GOVERNANCE"], var.purpose)
 error_message = "purpose: must be one of \"GCE_FIREWALL\", \"DATA_GOVERNANCE\", or left unset (null)."
 }
}

variable "purpose_data" {
 description = <<-EOT
 Optional purpose-specific data (`google_tags_tag_key.this.purpose_data`), only meaningful when
 `purpose` is set. **Effectively permanent once set**, per the same provider-documented
 constraint as `purpose`.

 For `purpose = "GCE_FIREWALL"`, the provider docs give the expected shape as:

 {
 network = "<project-name>/<vpc-name>"
 }

 For `purpose = "DATA_GOVERNANCE"`, the live docs/schema do not enumerate a fixed key set for
 `purpose_data` — pass whichever key/value pairs the target policy engine's current
 documentation requires; this module does not validate the map's contents beyond requiring
 `purpose` to be set whenever `purpose_data` is supplied.

 Leave `null` (the default) when `purpose` is unset.
 EOT
 type = map(string)
 default = null

 validation {
 condition = var.purpose_data == null || var.purpose != null
 error_message = "purpose_data: is only meaningful when purpose is also set — set purpose explicitly (\"GCE_FIREWALL\" or \"DATA_GOVERNANCE\") or leave purpose_data null."
 }
}

variable "allowed_values_regex" {
 description = <<-EOT
 Optional RE2-syntax regular expression constraint for dynamic tag values
 (`google_tags_tag_key.this.allowed_values_regex`). If set, this tag key implicitly allows
 dynamic tag values matching the regex, in addition to (or instead of) the explicit
 `google_tags_tag_value` resources this module creates via `var.tag_values`.

 A dynamic tag value matched by this regex has no corresponding `google_tags_tag_value`
 resource for this module to create — a caller using dynamic tag values composes the
 `tag_value` string directly in `terraform-google-tag-bindings` (via this module's `namespaced_name`
 output plus a value matching the regex), not through `var.tag_values`. See SCOPE.md Design
 decisions.

 Leave `null` (the default) to disable dynamic tag values entirely.
 EOT
 type = string
 default = null
}

variable "deletion_policy" {
 description = <<-EOT
 Deletion guard for the tag key (`google_tags_tag_key.this.deletion_policy`). One of:

 "DELETE" — the provider's own default; deleting the resource is allowed.
 "PREVENT" — this module's default (see the file-level comment above); `terraform destroy`
 or an `apply` that would delete this tag key fails outright while this value is
 set, protecting the stability of every downstream reference to this key's `id`.
 "ABANDON" — removes the resource from Terraform state without calling the API to delete it.

 This is independent of, and does not replace, the GCP API's own built-in refusal to delete a
 tag key that is actively referenced by an IAM conditional binding, an org policy, or a
 `google_tags_tag_binding` (see main.tf comment) — that protection applies regardless of this
 value.
 EOT
 type = string
 default = "PREVENT"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "tag_values" {
 description = <<-EOT
 Map of tag value `short_name` => configuration. Each entry creates one
 `google_tags_tag_value` attached to this module's tag key
 (`parent = google_tags_tag_key.this.id`). The map key becomes the tag value's `short_name`
 argument directly (never a separate field inside the object) and is the same key used in this
 module's `tag_value_ids` output — the output `terraform-google-tag-bindings`' `tag_value` variable
 expects.

 {
 "prod" = {
 description = "Production environment"
 deletion_policy = "PREVENT" # default — see below
 }
 "staging" = {
 description = "Staging environment"
 }
 "dev" = {
 description = "Development environment — safe to prune"
 deletion_policy = "DELETE" # explicit opt-out for a genuinely disposable value
 }
 }

 Field reference (verified against the live `hashicorp/google ~> 7.0` schema):

 - `description` (optional, default unset/`null`) — user-assigned description, must not exceed
 256 characters.
 - `deletion_policy` (optional, default `"PREVENT"`, house extension — see the file-level
 comment above) — one of `"DELETE"`, `"ABANDON"`, `"PREVENT"`.
 - `timeouts` (optional, default `null`) — per-value create/update/delete timeouts; the tag
 value resource supports all three (verified independently against the live schema, same as
 the tag key).

 **Force-new and permanent**: like the tag key, each tag value's `parent` (this key's `id`) and
 `short_name` (the map key) are "Input only" per the provider docs — renaming a map key destroys
 and recreates that tag value under a new `id`. Keep keys stable once a consuming module
 references `tag_value_ids["<short_name>"]`.

 This module never defaults `tag_values` to a non-empty map — an empty call produces a tag key
 with no values, the safe, inert result.
 EOT
 type = map(object({
 description = optional(string)
 deletion_policy = optional(string, "PREVENT")
 timeouts = optional(object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 }))
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, v in var.tag_values: length(k) >= 1 && length(k) <= 256 && !can(regex("['\"\\\\/]", k))
 ])
 error_message = "tag_values: each map key (tag value short_name) must be 1-256 characters and must not contain single quotes ('), double quotes (\"), backslashes (\\), or forward slashes (/), per the TagValue short_name format."
 }

 validation {
 condition = alltrue([
 for k, v in var.tag_values: v.description == null || length(v.description) <= 256
 ])
 error_message = "tag_values: each entry's description must not exceed 256 characters (TagValue description format)."
 }

 validation {
 condition = alltrue([
 for k, v in var.tag_values: contains(["DELETE", "ABANDON", "PREVENT"], v.deletion_policy)
 ])
 error_message = "tag_values: each entry's deletion_policy must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "timeouts" {
 description = <<-EOT
 Optional create/update/delete timeouts for `google_tags_tag_key.this`. Verified independently
 against the live schema: the tag key resource supports all three (unlike, e.g.,
 `terraform-google-kms-keyring`'s key ring, which supports only create/delete). Per-tag-value
 timeouts are configured individually via each `tag_values` entry's own `timeouts` field, not
 here.
 EOT
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}
