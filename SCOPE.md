# SCOPE.md — terraform-google-resource-tags

## Design intent
Provisions a single Resource Manager tag key and its tag values as a coherent unit, since a tag
value has no independent lifecycle meaning without a parent tag key (a tag key is the sole
namespace/uniqueness scope Resource Manager uses for its values — e.g. key `environment` with
values `prod`/`staging`/`dev`). Resource Manager tags are distinct from GCP labels: labels are
informational metadata only, while tags can drive IAM conditional bindings, org policies (via a
tag key's optional `purpose`, e.g. `GCE_FIREWALL`), and policy-driven access/cost governance. This
module creates the key and its values; it does **not** attach them to any resource — attachment is
`terraform-google-tag-bindings`' job, keeping "define the taxonomy" and "apply the taxonomy" as separate
concerns per the house composite/aggregation split.

## In scope
- `google_tags_tag_key.this` (single)
- `google_tags_tag_value.values` (`for_each` over `var.tag_values`, a `map(object(...))` keyed by
  tag value `short_name`)

## Out of scope / consumed by id
- `google_tags_tag_binding` — owned by `terraform-google-tag-bindings`, which references this module's
  `tag_value_ids` map output as its `tag_value` input. This module never attaches a tag value to
  any resource itself.
- The org/project this tag key is scoped under — `parent` is a caller-supplied resource name (see
  Provider gotchas for its required format), sourced from the composing root module, not invented
  or derived by this module.

## Consumes
| Input | Type | Source module |
|---|---|---|
| _(none — this is a foundational governance module; `parent` is a caller-supplied org/project resource name literal, not a sibling module's output)_ | | |

## 🔑 Required IAM Roles
- `roles/resourcemanager.tagAdmin` on the target organization or project — grants full control of
  TagKeys and TagValues (`resourcemanager.tagKeys.create`/`.update`/`.delete`,
  `resourcemanager.tagValues.create`/`.update`/`.delete`, and related permissions). **Verification
  note:** unlike `terraform-google-folder` (where the live provider docs explicitly name
  `roles/resourcemanager.folderCreator` as the required role), the `google_tags_tag_key`/
  `google_tags_tag_value` provider docs do not themselves cite a specific IAM role. `tagAdmin` is
  Google's documented predefined role for full tag lifecycle management; confirm it against the
  Google Cloud IAM predefined-roles reference (or `gcloud iam roles describe
  roles/resourcemanager.tagAdmin`) before treating this as verified ground truth in a compliance
  artifact.

## ☁️ GCP Prerequisites
- `cloudresourcemanager.googleapis.com` API enabled on the target organization/project. **Correction
  to note:** there is no separate `resourcemanager.googleapis.com` service — Resource Manager's
  actual API service name is `cloudresourcemanager.googleapis.com` across every GCP surface
  (folders, projects, org policy, tags). This is the same API name already used by
  `terraform-google-project-iam-bindings`, `terraform-google-log-sink`, and `terraform-google-project-services` in
  this library — confirmed by grepping their SCOPE.md/README files for precedent.
- Tag keys and tag values are subject to per-organization quotas (maximum TagKeys per org, maximum
  TagValues per TagKey) — this library's plan-only posture cannot surface a quota rejection until
  `apply`.
- **`parent` is restricted to `organizations/{org_id}` or `projects/{project_id_or_number}` only —
  folder-scoped tag keys are not supported by this resource** (confirmed against the live
  `hashicorp/google ~> 7.0` (7.39.0) schema/docs). A composition that tries to scope a tag key to a
  folder will fail only at `apply` as an API-level rejection, invisible to `terraform plan`.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `id` | Tag key resource id (`tagKeys/{{name}}`) | Compositions needing the raw key reference; `terraform-google-tag-bindings` typically uses `tag_value_ids` instead (see below) |
| `namespaced_name` | Tag key's namespaced name (`{parent}/{short_name}`) — the human-readable form | Compositions building a dynamic tag value string (`"${namespaced_name}/some-value"`) for `google_tags_tag_binding`'s dynamic-tag-value usage |
| `tag_value_ids` | Map of tag value `short_name` → `google_tags_tag_value.id` (`tagValues/{{name}}`) | `terraform-google-tag-bindings` — this is the argument its `tag_value` variable expects |

**Note on `self_link`**: neither `google_tags_tag_key` nor `google_tags_tag_value` exposes a
`self_link` attribute (confirmed against the live schema) — the same documented deviation already
established in `terraform-google-kms-keyring`'s SCOPE.md. This module's `primary_output` emits `id` only
(no `self_link` row), not an omission.

## Provider gotchas
- **`parent` is force-new and "Input only" on both resources** (the provider docs mark it
  explicitly `Input only`) — a tag key/value can never be re-parented in place; changing `parent`
  destroys and recreates.
- **Neither `google_tags_tag_key` nor `google_tags_tag_value` exposes a `labels` argument**
  (confirmed against the live schema — the only arguments are `parent`, `short_name`, `description`,
  `purpose`, `purpose_data`, `allowed_values_regex`, `deletion_policy` for the key, and `parent`,
  `short_name`, `description`, `deletion_policy` for the value). Per this suite's Rule 6
  escape-clause convention (established precedent in `terraform-google-kms-keyring`), this module omits a
  `labels` variable entirely rather than declaring a dead input.
- A tag key or tag value that is actively referenced by an IAM conditional binding, an org policy,
  or a `google_tags_tag_binding` **cannot be deleted while still referenced** — this is an
  apply-time-only failure this plan-only library cannot catch at `plan`.
- `tag_key.purpose` (`GCE_FIREWALL`, `DATA_GOVERNANCE`) and `purpose_data` are documented as
  effectively permanent once set ("a purpose cannot be changed once set") — verify current provider
  behavior (in-place rejection vs. force-new) for the specific combination before assuming either.
- `deletion_policy` defaults to `DELETE` **at the provider/schema level** on both resources;
  `PREVENT` (blocks destroy/apply-that-would-delete) and `ABANDON` (removes from state only) are
  also available — the same three-value enum already present on `google_kms_crypto_key`. **This
  module's own `deletion_policy` variable overrides the provider default to `PREVENT`** on both
  the tag key and every tag value — see Design decisions below for the rationale (distinct from
  the KMS crypto key precedent it superficially mirrors).
- `google_tags_tag_value.parent` expects the parent tag key's `id` in `tagKeys/{{name}}` format
  (not `short_name`, not `namespaced_name`) — `main.tf` must cross-reference
  `google_tags_tag_key.this.id`, never a hand-built string.

## Design decisions
- Mirrors the `terraform-google-kms-keyring` composite shape: one keystone (`google_tags_tag_key.this`)
  plus a `for_each`-managed child collection (`google_tags_tag_value.values`) keyed by tag value
  `short_name`, because tag values are never meaningfully created independently of a tag key.
- `tag_value_ids` (not the tag key `id`) is the load-bearing cross-module output — it is what
  `terraform-google-tag-bindings`' `tag_value` variable expects.
- This module does not attempt to pre-enumerate every value a caller might want when
  `allowed_values_regex` (dynamic tag values) is set on the key — a caller using dynamic tag values
  composes the `tag_value` string directly in `terraform-google-tag-bindings` (via `namespaced_name` +
  a value matching the regex) rather than through this module's `for_each` map, since a
  regex-matched dynamic value has no corresponding `google_tags_tag_value` resource to create.
- This module never defaults `tag_values` to a non-empty map — an empty call produces a tag key
  with no values, the safe, inert result, consistent with the house "empty call produces the safe
  resource" principle.
- **`deletion_policy` default decision (Phase 3, house Secure-by-default table extension — this
  suite has no pre-existing Resource Manager tags row):** both the tag key and every tag value
  default to `deletion_policy = "PREVENT"`, superficially mirroring the `terraform-google-kms-keyring`
  crypto key precedent, but for a materially different reason. A Cloud KMS crypto key's own
  destroy semantics are genuinely data-destructive (disabling the key schedules irreversible
  destruction of previously-encrypted data) even when nothing currently references it. A Resource
  Manager tag key/value is different: the GCP API itself already refuses to delete a tag
  key/value that is actively referenced by an IAM conditional binding, an org policy, or a
  `google_tags_tag_binding` — so an *actively used* tag is already protected without this module's
  help. `PREVENT` is still the safer default here for a distinct reason: a tag key/value that is
  NOT currently referenced (e.g. one a caller is about to wire into `terraform-google-tag-bindings` or
  `terraform-google-folder.tags` in the same or a follow-up apply, or one whose `for_each` key was
  accidentally dropped from `var.tag_values`) would otherwise destroy and recreate cleanly at the
  API level — but every downstream reference to its `id` (a `tagValues/{{name}}`-format string
  baked into another module's state) breaks the moment the underlying resource is replaced, since
  a new tag value gets a new generated id. `PREVENT` guards taxonomy-id stability for a governance
  primitive other modules reference by id, not data loss. Opt out per tag key (`deletion_policy`)
  or per tag value entry (`tag_values["<short_name>"].deletion_policy`) by setting `"DELETE"`
  (restores the provider's own default destroy semantics) or `"ABANDON"`.
