# ☁️ Google Cloud **Resource Manager Tags** Terraform Module

> Provisions a single Resource Manager tag key (`google_tags_tag_key`) and its tag values
> (`google_tags_tag_value`, `for_each`-managed) as one coherent taxonomy unit — the tag-definition
> source `terraform-google-tag-bindings` and `terraform-google-folder` consume by id. Targets
> `hashicorp/google ~> 7.0`, Terraform `>= 1.12.0`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/hashicorp%2Fgoogle-~%3E7.0-4285F4?logo=googlecloud&logoColor=white)
![Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-Composite-8957E5)
![Resources](https://img.shields.io/badge/resources-2%20resources-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-174EA6)

---

## 🧩 Overview

- 🏷️ Provisions one Resource Manager tag key (`google_tags_tag_key.this`) — the sole
 namespace/uniqueness scope Resource Manager uses for its values (e.g. key `environment` with
 values `prod`/`staging`/`dev`).
- 🔖 Manages any number of tag values (`google_tags_tag_value.values`) via `for_each` over
 `var.tag_values`, keyed directly by tag value `short_name`.
- 🧭 Supports an optional policy-engine `purpose` (`GCE_FIREWALL`, `DATA_GOVERNANCE`) with
 `purpose_data`, and `allowed_values_regex` for dynamic tag values matched by pattern rather than
 created as discrete resources.
- 🛡️ `deletion_policy = "PREVENT"` by default on both the tag key and every tag value — a
 house extension protecting the id-stability of a governance taxonomy other modules reference by
 id (see 🧱 Design Principles).
- 🚫 Never defaults `tag_values` to a non-empty map — an empty call produces a tag key with no
 values, the safe, inert result.
- 🔌 Does **not** attach any tag to a resource — attachment is `terraform-google-tag-bindings`' job
 (or `terraform-google-folder`'s `tags` argument at folder-creation time); this module only defines
 the taxonomy.

> 💡 **Why it matters:** Resource Manager tags are distinct from GCP labels — labels are
> informational metadata only, while tags can drive IAM conditional bindings, org policies (via
> `purpose`), and policy-driven access/cost governance. This module is the sole source of tag key
> and tag value ids in the GCP catalog; `terraform-google-tag-bindings` and `terraform-google-folder` both
> consume its `tag_value_ids` output rather than creating their own tag values.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

This module has **no upstream Consumes entry** — it is a foundational governance module, on the
same tier as `terraform-google-kms-keyring`. The diagram below renders it as the source node, with
outbound edges to both known consuming siblings (per SCOPE.md's Emits table).

```mermaid
flowchart LR
 tags["terraform-google-resource-tags"]:::self
 bindings["terraform-google-tag-bindings"]:::sibling
 folder["terraform-google-folder"]:::sibling

 tags -->|"tag_value_ids (bind tag to project/folder/org)"| bindings
 tags -->|"tag_value_ids + id (attach at folder-creation time)"| folder

 classDef self fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:2px;
 classDef sibling fill:#ECEFF1,color:#263238,stroke:#90A4AE,stroke-width:1px;
```

*Validated via the Mermaid Chart MCP (`validate_and_render_mermaid_diagram`) before embedding.*

---

## 🧬 What this builds

```mermaid
flowchart TB
 subgraph Module["terraform-google-resource-tags"]
 direction TB
 key["google_tags_tag_key.this<br/>(keystone)"]:::keystone
 keyto["timeouts (dynamic)<br/>create/update/delete"]:::nested
 values["google_tags_tag_value.values<br/>for_each var.tag_values"]:::child
 valuesto["timeouts (dynamic)<br/>create/update/delete"]:::nested
 end

 key -->|"parent = google_tags_tag_key.this.id"| values
 key --> keyto
 values --> valuesto

 classDef keystone fill:#174EA6,color:#FFFFFF,stroke:#0D47A1,stroke-width:2px;
 classDef child fill:#4285F4,color:#FFFFFF,stroke:#174EA6,stroke-width:2px;
 classDef nested fill:#ECEFF1,color:#263238,stroke:#90A4AE,stroke-width:1px;
```

*Validated via the Mermaid Chart MCP before embedding.*

**Resource inventory (2 resources):**

| Resource | Count | Role |
|---|---|---|
| `google_tags_tag_key.this` | 1 | Keystone tag key, scopes the namespace/uniqueness for its values |
| `google_tags_tag_value.values` | `for_each` over `var.tag_values` | Tag values, each attached to the keystone via `parent = google_tags_tag_key.this.id` |

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/google` | `~> 7.0` |
| Provider block | None — the caller's root module configures `google` (ADC, WIF, or a service-account key per our authentication model) |

**Schema notes that bite:**

- **Neither resource exposes a `self_link` attribute.** Confirmed against the live schema for
 both `google_tags_tag_key` and `google_tags_tag_value` — the same documented deviation already
 established in `terraform-google-kms-keyring`'s SCOPE.md/README. This module's outputs deliberately
 omit a `self_link` row (see 🧾 Outputs).
- **Neither resource exposes a `labels` argument at all.** The only arguments on the key are
 `parent`, `short_name`, `description`, `purpose`, `purpose_data`, `allowed_values_regex`,
 `deletion_policy`; the only arguments on the value are `parent`, `short_name`, `description`,
 `deletion_policy`. Per the Rule 6 escape clause (same precedent as `terraform-google-kms-keyring`),
 this module declares no `labels` variable.
- **`parent` is force-new and "Input only" on both resources.** The provider docs mark this field
 explicitly `Input only` — a tag key/value can never be re-parented in place; changing `parent`
 destroys and recreates.
- **`google_tags_tag_key.parent` accepts only `organizations/{org_id}` or
 `projects/{project_id_or_number}` — folder-scoped tag keys are not supported.** Confirmed
 against the live `hashicorp/google ~> 7.0` (7.39.0) schema/docs. A composition that supplies a
 `folders/{folder_id}` value plans successfully (this is a plain string argument) but is rejected
 only at `apply`, invisible to `terraform validate`/`plan`.
- **`purpose`/`purpose_data` are effectively permanent once set.** The provider docs state "a
 purpose cannot be changed once set" for both fields. Verify current provider behavior (in-place
 rejection vs. force-new) for your specific combination before assuming either.
- **API service name correction.** There is no separate `resourcemanager.googleapis.com` service
 — Resource Manager's actual API service name is `cloudresourcemanager.googleapis.com` across
 every GCP surface (folders, projects, org policy, tags), the same name already used by
 `terraform-google-project-iam-bindings`, `terraform-google-log-sink`, and `terraform-google-project-services`.
- **Provider-native `deletion_policy` default is `"DELETE"` on both resources; this module
 overrides it to `"PREVENT"`.** This is a deliberate house extension, not a schema fact — see
 🧱 Design Principles for the rationale (distinct from the KMS crypto key precedent this mirrors
 superficially).
- **`google_tags_tag_key.this.name` is NOT the human-readable `short_name`.** The live schema
 documents `name` as "the generated numeric id for the TagKey" (a computed, output-only
 attribute) — the human-readable identifier a caller supplies is `short_name` (an `Input only`
 argument). This module does not emit a `name` output to avoid the ambiguity; use `id` or
 `namespaced_name` instead (see 🧾 Outputs).

---

## 🔑 Required IAM Roles

- `roles/resourcemanager.tagAdmin` on the target organization or project — grants full control of
 TagKeys and TagValues (`resourcemanager.tagKeys.create`/`.update`/`.delete`,
 `resourcemanager.tagValues.create`/`.update`/`.delete`, and related permissions).

> ⚠️ **Verification note:** unlike some other modules in this catalog where the live provider
> docs explicitly name a required IAM role, the `google_tags_tag_key`/`google_tags_tag_value`
> provider docs do not themselves cite a specific IAM role. `tagAdmin` is Google's documented
> predefined role for full tag lifecycle management; confirm it against the Google Cloud IAM
> predefined-roles reference (or `gcloud iam roles describe roles/resourcemanager.tagAdmin`)
> before treating this as verified ground truth in a compliance artifact.

*(Sourced directly from SCOPE.md — not re-derived.)*

---

## ☁️ GCP Prerequisites

- `cloudresourcemanager.googleapis.com` API enabled on the target organization/project (via
 `terraform-google-project-services`, applied before this module per the house recommended authoring
 order). **Correction to note:** there is no separate `resourcemanager.googleapis.com` service —
 Resource Manager's actual API service name is `cloudresourcemanager.googleapis.com`.
- Tag keys and tag values are subject to per-organization quotas (maximum TagKeys per org, maximum
 TagValues per TagKey) — this library's plan-only posture cannot surface a quota rejection until
 `apply`.
- **`parent` is restricted to `organizations/{org_id}` or `projects/{project_id_or_number}` only
 — folder-scoped tag keys are not supported by this resource.** A composition that tries to
 scope a tag key to a folder will fail only at `apply` as an API-level rejection, invisible to
 `terraform plan`.

*(Sourced directly from SCOPE.md — not re-derived.)*

---

## 📁 Module Structure

```
terraform-google-resource-tags/
├── providers.tf # required_providers (hashicorp/google ~> 7.0) + required_version — no provider {} block
├── variables.tf # parent, short_name, description, purpose, purpose_data, allowed_values_regex, deletion_policy, tag_values, timeouts
├── main.tf # google_tags_tag_key.this + google_tags_tag_value.values (for_each)
├── outputs.tf # id, namespaced_name, tag_value_ids — no self_link (see Architecture Notes)
├── README.md # this file
├── SCOPE.md # cross-module contract
└── examples/ # runnable example(s) matching the Quick Start below
```

---

## ⚙️ Quick Start

```hcl
# Caller's root module configures the google provider (ADC, WIF, or a service-account key) —
# this module never declares project/region/zone/credentials variables.

module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "environment"

  tag_values = {
    "prod"    = { description = "Production environment" }
    "staging" = { description = "Staging environment" }
    "dev"     = { description = "Development environment" }
  }
}
```

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| _(none — this is a foundational governance module; `parent` is a caller-supplied org/project resource name literal, not a sibling module's output)_ | | |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Tag key resource id (`tagKeys/{{name}}`) | Compositions needing the raw key reference; `terraform-google-folder`'s `tags` map key |
| `namespaced_name` | Tag key's namespaced name (`{parent}/{short_name}`) — the human-readable form | Compositions building a dynamic tag value string (`"$${namespaced_name}/some-value"`) for `google_tags_tag_binding`'s dynamic-tag-value usage |
| `tag_value_ids` | Map of tag value `short_name` → `google_tags_tag_value.id` (`tagValues/{{name}}`) | `terraform-google-tag-bindings`' `tag_value` variable; `terraform-google-folder`'s `tags` map value |

> ℹ️ No `self_link` row — neither `google_tags_tag_key` nor `google_tags_tag_value` exposes a
> `self_link` attribute. This is a deliberate, documented deviation from the library's default "id
> then self_link" ordering, not an omission.

---

## 📚 Example Library

<details><summary><strong>1 · Minimal tag key, no values</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "cost-center"
}
```

> ℹ️ `tag_values` defaults to `{}` — a tag key with no values is a valid, safe starting point for
> a composition that adds values in a later apply.

</details>

<details><summary><strong>2 · Environment tag key with three values</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "environment"

  tag_values = {
    "prod"    = {}
    "staging" = {}
    "dev"     = {}
  }
}
```

> 💡 Each `tag_values` map key becomes the tag value's `short_name` directly — no separate field
> needed inside the object for an entry with no description.

</details>

<details><summary><strong>3 · Descriptions on the tag key and its values</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent      = "projects/casey-prod-governance"
  short_name  = "environment"
  description = "Deployment environment classification for cost and access governance"

  tag_values = {
    "prod"    = { description = "Production environment — customer-facing workloads" }
    "staging" = { description = "Pre-production validation environment" }
    "dev"     = { description = "Development environment — safe to prune" }
  }
}
```

> ℹ️ `description` must not exceed 256 characters on both the tag key and each tag value —
> enforced by this module's own `validation {}` blocks at `plan` time.

</details>

<details><summary><strong>4 · Organization-scoped parent</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "organizations/123456789012"
  short_name = "data-classification"

  tag_values = {
    "public"       = {}
    "internal"     = {}
    "restricted"   = {}
    "confidential" = {}
  }
}
```

> ⚠️ An org-scoped tag key is visible to every project under that organization — confirm this is
> the intended scope rather than `projects/{project_id_or_number}` before applying. `parent` is
> force-new; re-scoping from org to project (or vice versa) destroys and recreates the key and
> every child tag value.

</details>

<details><summary><strong>5 · GCE_FIREWALL purpose with purpose_data</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-networking"
  short_name = "firewall-tier"

  purpose = "GCE_FIREWALL"
  purpose_data = {
    network = "casey-prod-networking/casey-prod-vpc"
  }

  tag_values = {
    "web"      = {}
    "app"      = {}
    "database" = {}
  }
}
```

> 🔒 `purpose` and `purpose_data` are effectively permanent once set — the provider docs state "a
> purpose cannot be changed once set." Confirm the target VPC/network reference before the first
> `apply`.

</details>

<details><summary><strong>6 · DATA_GOVERNANCE purpose</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "organizations/123456789012"
  short_name = "data-governance-tier"
  purpose    = "DATA_GOVERNANCE"

  tag_values = {
    "pii"       = { description = "Contains personally identifiable information" }
    "financial" = { description = "Contains member/borrower financial data (PII)" }
  }
}
```

> ℹ️ The live docs/schema do not enumerate a fixed `purpose_data` key set for `DATA_GOVERNANCE` —
> this module does not validate its contents beyond requiring `purpose` to be set whenever
> `purpose_data` is supplied.

</details>

<details><summary><strong>7 · Dynamic tag values via allowed_values_regex</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent               = "projects/casey-prod-governance"
  short_name           = "build-id"
  allowed_values_regex = "^[0-9]{1,10}$"

  # No tag_values entries — every dynamically matched value has no corresponding
  # google_tags_tag_value resource for this module to create.
}
```

> ℹ️ A dynamic tag value matched by `allowed_values_regex` has no corresponding
> `google_tags_tag_value` resource — a caller using dynamic tag values composes the `tag_value`
> string directly in `terraform-google-tag-bindings` (via this module's `namespaced_name` output plus a
> value matching the regex), not through `tag_values`. See SCOPE.md Design decisions.

</details>

<details><summary><strong>8 · A second, independent tag key (multiple module instantiations)</strong></summary>

```hcl
module "environment_tag" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "environment"

  tag_values = {
    "prod" = {}
    "dev"  = {}
  }
}

module "cost_center_tag" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "cost-center"

  tag_values = {
    "platform-eng" = {}
    "data-science" = {}
  }
}
```

> ℹ️ This module manages exactly one tag key per instantiation. A caller needing several
> independent tag keys under the same parent instantiates the module once per key.

</details>

<details><summary><strong>9 · Custom create/update/delete timeouts (tag key)</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "environment"

  timeouts = {
    create = "20m"
    update = "20m"
    delete = "20m"
  }

  tag_values = {
    "prod" = {}
  }
}
```

> ℹ️ The tag key's `timeouts` block supports all three operations — verified independently
> against the live schema (unlike, e.g., `terraform-google-kms-keyring`'s key ring, which supports only
> `create`/`delete`).

</details>

<details><summary><strong>10 · Per-value custom timeouts</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "environment"

  tag_values = {
    "prod" = {
      timeouts = {
        create = "20m"
        update = "20m"
        delete = "20m"
      }
    }
  }
}
```

> ℹ️ Per-value timeouts are configured individually via each `tag_values` entry's own `timeouts`
> field — independent of the tag key's own `timeouts` variable.

</details>

<details><summary><strong>11 · Opting out of the deletion guard for a disposable dev value</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "projects/casey-prod-governance"
  short_name = "environment"

  tag_values = {
    "prod" = {}
    "sandbox" = {
      description     = "Ephemeral sandbox value — safe to delete"
      deletion_policy = "DELETE"
    }
  }
}
```

> ⚠️ `deletion_policy` defaults to `"PREVENT"` on every tag value. Setting it to `"DELETE"`
> restores the provider's own default destroy semantics — only appropriate for values that are
> never referenced by anything a caller cares about preserving by id.

</details>

<details><summary><strong>12 · Opting out of the deletion guard at the tag-key level (ABANDON)</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent          = "projects/casey-sandbox"
  short_name      = "temp-experiment-tag"
  deletion_policy = "ABANDON"

  tag_values = {
    "variant-a" = {}
    "variant-b" = {}
  }
}
```

> ⚠️ `"ABANDON"` removes the tag key from Terraform state without calling the API to delete it —
> the tag key and its values persist in the project, untracked. Reserve this for a genuinely
> throwaway sandbox experiment, not production taxonomy.

</details>

<details><summary><strong>13 · Combining description, purpose, and values in one realistic taxonomy definition</strong></summary>

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent      = "organizations/123456789012"
  short_name  = "environment"
  description = "standard environment classification, applied at project and folder scope"
  purpose     = "DATA_GOVERNANCE"

  tag_values = {
    "prod" = {
      description     = "Production — customer-facing, deletion-guarded by default"
      deletion_policy = "PREVENT"
    }
    "staging" = {
      description = "Pre-production validation"
    }
    "dev" = {
      description     = "Development — safe to prune"
      deletion_policy = "DELETE"
    }
  }
}
```

> 💡 A realistic taxonomy definition mixes the module's default `deletion_policy = "PREVENT"`
> (for values that must not silently disappear) with explicit `"DELETE"` opt-outs (for genuinely
> disposable values) in the same `tag_values` map.

</details>

<details><summary><strong>14 · 🏗️ End-to-end composition</strong></summary>

Wires this module's `tag_value_ids` output into both documented downstream consumers:
`terraform-google-tag-bindings` (attaching a tag value to an existing project) and `terraform-google-folder`
(attaching tags at folder-creation time via its `tags` argument), reflecting the Emits/Consumed-by
relationships in both modules' SCOPE.md files.

```hcl
module "resource_tags" {
  source = "git::https://github.com/microsoftexpert/terraform-google-resource-tags.git?ref=v1.0.0"

  parent     = "organizations/123456789012"
  short_name = "environment"

  tag_values = {
    "prod"    = { description = "Production environment" }
    "staging" = { description = "Staging environment" }
  }
}

# Consumer 1 — bind the "prod" tag value directly to an existing project via
# terraform-google-tag-bindings. Consumes tag_value_ids (Emits table row), never the tag key id alone.
module "tag_bindings" {
  source = "git::https://github.com/microsoftexpert/terraform-google-tag-bindings.git?ref=v1.0.0"

  bindings = {
    "prod-project-env-tag" = {
      parent    = "//cloudresourcemanager.googleapis.com/projects/123456789012"
      tag_value = module.resource_tags.tag_value_ids["prod"]
    }
  }
}

# Consumer 2 — attach the "staging" tag value at folder-creation time via terraform-google-folder's
# `tags` argument, which expects a { "tagKeys/{id}" = "tagValues/{id}" } map. Consumes both this
# module's `id` (as the map key) and `tag_value_ids` (as the map value).
module "staging_folder" {
  source = "git::https://github.com/microsoftexpert/terraform-google-folder.git?ref=v1.0.0"

  display_name = "Staging"
  parent       = "organizations/123456789012"

  tags = {
    (module.resource_tags.id) = module.resource_tags.tag_value_ids["staging"]
  }
}
```

> ⚠️ `terraform-google-folder`'s `tags` argument is create-time-only and force-new — per that module's
> own provider docs, "modifying this field after creation will trigger recreation." Changing which
> tag value is attached to an existing folder later requires `terraform-google-tag-bindings` instead.
>
> ℹ️ No explicit `depends_on` is needed in either composition — the implicit reference through
> `tag_value_ids`/`id` is sufficient for Terraform's graph ordering. Allow for IAM propagation lag
> (up to ~60 seconds) if a composition also grants `roles/resourcemanager.tagUser` to the
> applying principal in the same apply.

</details>

---

## 📥 Inputs

| Variable | Type | Default | Notes |
|---|---|---|---|
| `parent` | `string` | — (required) | Force-new, "Input only"; `organizations/{org_id}` or `projects/{project_id_or_number}` only — no folder scope |
| `short_name` | `string` | — (required) | Force-new, "Input only"; 1-256 chars, no `'`/`"`/`\`/`/` |
| `description` | `string` | `null` | ≤ 256 characters |
| `purpose` | `string` | `null` | One of `GCE_FIREWALL`, `DATA_GOVERNANCE`; effectively permanent once set |
| `purpose_data` | `map(string)` | `null` | Only meaningful when `purpose` is set |
| `allowed_values_regex` | `string` | `null` | RE2 syntax, for dynamic tag values |
| `deletion_policy` | `string` | `"PREVENT"` | House extension — one of `DELETE`/`ABANDON`/`PREVENT` |
| `tag_values` | `map(object({...}))` | `{}` | Keyed by tag value `short_name` — see full schema below |
| `timeouts` | `object({create, update, delete})` | `null` | Applies to the tag key only |

<details><summary><strong>Full <code>tag_values</code> object schema</strong></summary>

```hcl
variable "tag_values" {
  type = map(object({
    description     = optional(string)
    deletion_policy = optional(string, "PREVENT")
    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
      delete = optional(string)
    }))
  }))
  default = {}
}
```

</details>

<details><summary><strong>Full <code>timeouts</code> object schema (tag key)</strong></summary>

```hcl
variable "timeouts" {
  type = object({
    create = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

</details>

---

## 🧾 Outputs

| Output | Description | Sensitive |
|---|---|---|
| `id` | Tag key Terraform-internal resource id (`tagKeys/{{name}}`) | No |
| `namespaced_name` | Tag key namespaced name (`{parent}/{short_name}`) | No |
| `tag_value_ids` | Map of tag value `short_name` → tag value id (the load-bearing cross-module output) | No |

> ℹ️ No `self_link` output — see 🔌 Cross-Module Contract and 🧠 Architecture Notes.

---

## 🧠 Architecture Notes

- **`parent` is force-new and "Input only" on both resources.** A tag key/value can never be
 re-parented in place; changing `parent` destroys and recreates it, and transitively every
 `google_tags_tag_value` child (since each value's own `parent` is the key's `id`).
- **Neither resource exposes a `labels` argument.** Per the Rule 6 escape clause (same precedent
 as `terraform-google-kms-keyring`), this module declares no `labels` variable at all rather than a
 dead input with no home on either resource.
- **A tag key/value in active use cannot be deleted while still referenced.** The GCP API itself
 refuses to delete a tag key or tag value that is actively referenced by an IAM conditional
 binding, an org policy, or a `google_tags_tag_binding` — an apply-time-only failure this
 plan-only library cannot catch at `plan`.
- **`purpose`/`purpose_data` are effectively permanent once set.** The provider docs state "a
 purpose cannot be changed once set" for both. Verify current provider behavior (in-place
 rejection vs. force-new) for the specific combination before assuming either.
- **No `self_link` output.** Neither `google_tags_tag_key` nor `google_tags_tag_value` exposes a
 `self_link` attribute in the live schema — the same documented deviation already established in
 `terraform-google-kms-keyring`. This module's `primary_output` emits `id` only.
- **Corrected API service name.** The Resource Manager API's actual service name is
 `cloudresourcemanager.googleapis.com` — there is no separate `resourcemanager.googleapis.com`
 service, despite the name superficially suggesting otherwise.
- **`deletion_policy` defaults to `"PREVENT"` on both resources — a house extension, not the
 provider's own default (`"DELETE"`).** See 🧱 Design Principles for the full rationale: unlike
 `terraform-google-kms-keyring`'s crypto key (where destroy is genuinely data-destructive), a Resource
 Manager tag's own API already blocks deletion while actively referenced — `PREVENT` here instead
 guards the id-stability of a governance primitive other modules reference by id.
- **Implicit dependency ordering.** `google_tags_tag_value.values` references
 `google_tags_tag_key.this.id` directly — there is no explicit `depends_on` between the two
 resources; Terraform's graph ordering follows the reference.
- **`for_each` key stability.** `tag_values` map keys become the GCP resource `short_name` and the
 key used in the `tag_value_ids` output. Renaming a key is a destroy/recreate under a new `id`
 (Terraform sees a removed + an added resource), not an in-place rename — keep keys stable once a
 consuming module references the corresponding `tag_value_ids` map entry.
- **IAM propagation delay.** This module grants no IAM itself, but a composition that grants
 `roles/resourcemanager.tagAdmin` or `roles/resourcemanager.tagUser` immediately before this
 module's (or a downstream `terraform-google-tag-bindings`) apply may see a transient permission-denied
 error for up to ~60 seconds after the grant.

---

## 🧱 Design Principles

| Concern | Secure default | Opt-out (explicit) |
|---|---|---|
| Tag key/value accidental destroy (Resource Manager tags — house extension, no pre-existing row in this suite's Secure-by-default table) | `deletion_policy = "PREVENT"` on both the tag key and every tag value. Distinct rationale from the `terraform-google-kms-keyring` crypto key precedent it superficially mirrors: a tag key/value already cannot be deleted by the API while actively referenced by an IAM conditional binding, org policy, or tag binding — `PREVENT` instead guards the *id stability* of a not-yet-referenced (or momentarily unreferenced) taxonomy entry that another module's state may already point to by id | Caller sets `"DELETE"` (restores the provider's own destroy semantics) or `"ABANDON"` per tag key (`deletion_policy`) or per tag value entry (`tag_values["<short_name>"].deletion_policy`) |
| Tag attachment scope | This module never attaches a tag to any resource — attachment is `terraform-google-tag-bindings`' (or `terraform-google-folder`'s `tags` argument's) job, keeping "define the taxonomy" and "apply the taxonomy" as separate concerns | N/A — by design; use the downstream modules to attach |
| Dynamic tag values | `allowed_values_regex` defaults to `null` (disabled) — dynamic values are an explicit opt-in, not a default-on convenience | Caller sets `allowed_values_regex` explicitly |
| Empty call | `tag_values` defaults to `{}` — a tag key with no values, the safe, inert result | Caller supplies `tag_values` entries explicitly |
| `labels` | Not exposed — neither resource has a `labels` argument in the live schema (Rule 6 escape clause) | N/A — no home on either resource |

---

## 🚀 Runbook

```powershell
cd C:\GitHubCode\newgooglecloudmodules\terraform-google-resource-tags
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin `?ref=v1.0.0` when consuming this module — never a branch. This library is plan-only; a human
applies from CI with valid Workload Identity Federation or ADC credentials.

---

## 🧪 Testing

- `terraform init -backend=false`, `terraform validate`, and `terraform fmt -check` are the
 **entire** offline proof gate for this module — all three pass cleanly as of this authoring
 session, against the actually-resolved `hashicorp/google` provider version 7.39.0.
- `validate`/`fmt` confirm internal type/reference consistency and canonical formatting only.
 Neither can catch GCP API-level rejections (quota, org policy, an actively-referenced tag key/
 value blocking deletion, IAM propagation) — those surface only at `apply` time, against a real
 project, from a human-run CI pipeline with valid credentials.
- The `examples/` directory exists so a consuming GitHub Actions workflow can run a real
 `terraform plan` against a real project as part of that pipeline's own review gate; this library
 only guarantees the example is syntactically and structurally sound in isolation.

---

## 💬 Example Output

```
$ terraform output

id = "tagKeys/281474976710656"
namespaced_name = "casey-prod-governance/environment"
tag_value_ids = {
 "prod" = "tagValues/281474976710700"
 "staging" = "tagValues/281474976710701"
 "dev" = "tagValues/281474976710702"
}
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `Error: parent: must be of the form "organizations/{org_id}"...` at plan time | `parent` supplied as `folders/{folder_id}`, a bare project id with no `projects/` prefix, or an otherwise malformed string | Use exactly `organizations/{numeric_id}` or `projects/{project_id_or_number}` — folder-scoped tag keys are not supported by `google_tags_tag_key` |
| `terraform plan` shows no error but `apply` fails with a folder-scope rejection | A `parent` value was hand-edited outside this module's `validation {}` coverage, or the API itself enforces a constraint this plan-only library cannot see | Confirm `parent` is org- or project-scoped; this library cannot catch API-level rejections at `plan` |
| `terraform destroy` fails with a `deletion_policy` error | `deletion_policy = "PREVENT"` (the module default) on the tag key or a tag value | Expected behavior — the guard is doing its job. Change `deletion_policy` to `"ABANDON"` or `"DELETE"` explicitly, re-apply, then destroy |
| `apply` fails with a permission-denied or "tag value in use" error when destroying a tag value | The tag value is actively referenced by an IAM conditional binding, an org policy, or a `google_tags_tag_binding` | Remove the referencing binding/policy/tag binding first, then retry the destroy |
| `Error: purpose_data: is only meaningful when purpose is also set` at plan time | `purpose_data` was supplied without also setting `purpose` | Set `purpose` explicitly (`"GCE_FIREWALL"` or `"DATA_GOVERNANCE"`) or remove `purpose_data` |
| A downstream `terraform-google-tag-bindings` or `terraform-google-folder` apply fails with a permission-denied error right after this module's tag value is created | IAM propagation lag (up to ~60 seconds) after granting `roles/resourcemanager.tagUser`, or the tag value has not yet finished creating | Retry after the propagation window; confirm the implicit reference (via `tag_value_ids`) is present so Terraform orders the applies correctly |
| A renamed `tag_values` map key results in an unexpected destroy/recreate instead of an in-place rename | `short_name` is "Input only" — renaming a map key is seen by Terraform as removing one tag value and adding another, each with a new `id` | Expected behavior; keep `tag_values` keys stable once a consuming module references `tag_value_ids["<short_name>"]` |

---

## 🔗 Related Docs

- [`google_tags_tag_key` provider reference](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/tags_tag_key)
- [`google_tags_tag_value` provider reference](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/tags_tag_value)
- Sibling modules: `terraform-google-tag-bindings`, `terraform-google-folder`
- This module's [`SCOPE.md`](./SCOPE.md)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
