# Policy test fixtures

Each file is a Terraform plan in the JSON shape that `terraform show -json` prints.
The files are written by hand and trimmed to the attributes the rules read, plus
enough names and addresses to recognise each resource. The rules read only
`planned_values`.

| Folder | Expectation |
|---|---|
| `compliant/` | Every file must pass the policy. |
| `noncompliant/` | Every file must be rejected with at least one violation. |

Run all of them from the repository root. This needs Conftest only, with no Azure account and no Terraform:

```bash
./tests/run-policy-tests.sh
```

The script checks each noncompliant file on its own and stops with exit code 1 if
any of them passes, or if any compliant file is rejected. CI runs the same script
in the `policy-tests` job.

## Compliant fixtures

| File | What it shows |
|---|---|
| `mx_central.json` | The resources of `environments/mx-central`, all in `mexicocentral`, data resources tagged `personal`. |
| `us_east2.json` | The resources of `environments/us-east2`, all in `eastus2`, data resources tagged `non-personal`. |
| `storage_zrs.json` | `ZRS` replication is allowed: the copies stay in the account's own region. |
| `non_personal_data_in_mexico.json` | Non-personal data may be kept in `mexicocentral` too. |
| `data_source_is_skipped.json` | A data source (`"mode": "data"`) is not a resource Terraform creates, so the rules skip it. |

## Noncompliant fixtures

Each file has one thing wrong, so that only one rule can reject it. The two
`storage_all_violations*` files are the exception.

| File | The one thing wrong |
|---|---|
| `storage_wrong_region.json` | A storage account in `westeurope`. |
| `key_vault_wrong_region.json` | A Key Vault in `westeurope`. The region rule is not limited to storage. |
| `virtual_network_wrong_region.json` | A virtual network in `westeurope`. |
| `location_missing.json` | A Key Vault with no `location`, as when the value is only known after apply. |
| `location_global.json` | A resource with location `global`. Azure does not accept that value for this type; the file only isolates the rule. |
| `storage_geo_replication.json` | `GRS` replication. |
| `storage_replication_missing.json` | No `account_replication_type`. |
| `storage_cross_tenant_replication.json` | Cross-tenant replication enabled. |
| `storage_cross_tenant_replication_missing.json` | No `cross_tenant_replication_enabled`. |
| `violation_in_nested_module.json` | `GRS` replication on a storage account two module levels down. |
| `data_classification_missing.json` | A storage account without the `data_classification` tag. |
| `data_classification_tags_null.json` | A storage account whose `tags` are `null`. |
| `data_classification_invalid.json` | `data_classification = "internal"`, which is not an allowed value. |
| `personal_data_outside_mexico.json` | A storage account tagged `personal` in `eastus2`. |
| `unreviewed_resource_type.json` | A PostgreSQL server. Its region and tag are fine, but the policy has no rules for the type. |
| `not_a_plan.json` | A JSON file with no `planned_values`. |
| `vnet_peering.json` | A VNet peering. |
| `storage_all_violations.json` | Wrong region, `GRS`, cross-tenant replication and no tag, on a top-level resource. |
| `storage_all_violations_in_module.json` | The same four violations on a resource inside a module. It checks that the rules read inside modules. |

When you add a rule, add a noncompliant fixture with that one violation and
nothing else wrong, so a pass or a failure can only come from the new rule.
To check that a rule is covered, delete it and run the script: at least one
fixture must be reported as "passed but must fail".
