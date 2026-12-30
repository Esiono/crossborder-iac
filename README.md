# CrossBorder-IaC

🇪🇸 [Leer en español](README.es.md)

**A pull-request check that fails when a Terraform change would place or copy data outside the Azure regions a company has approved.**

The example is a fictional company that runs on Azure in Mexico and the United States. Its policy: resources live only in Mexico Central or East US 2, and personal data lives only in Mexico Central.

This is a reference implementation. It has been validated with `terraform plan` and policy tests, not deployed end to end.

## Try it without an Azure account

You need Git, Bash and [Conftest](https://www.conftest.dev/install/) (CI uses 0.71.1).

```bash
git clone https://github.com/Esiono/crossborder-iac.git
cd crossborder-iac
./tests/run-policy-tests.sh
```

It checks sample Terraform plans against the policy and ends with:

```text
PASSED: 5 compliant and 19 noncompliant fixture(s) behaved as expected.
```

To see one violation, test a plan that puts personal data in the US:

```bash
conftest test tests/fixtures/noncompliant/personal_data_outside_mexico.json
```

It fails, as intended:

```text
FAIL - tests/fixtures/noncompliant/personal_data_outside_mexico.json - crossborder.storage - XB-002: Resource 'module.storage.azurerm_storage_account.main' is tagged data_classification = personal and is in region 'eastus2'. Personal data may only be kept in mexicocentral.
```

## How it works

1. **Terraform modules** for storage, Key Vault, networking and logging accept only the two approved regions.
2. **GitHub Actions** runs `terraform plan` for both environments on pull requests that change the Terraform code, the policy or the tests.
3. **Conftest** checks each plan against the [OPA policy](policies/storage_residency.rego). Any violation fails the check.
4. **Checkov** scans the code for general security problems.

## Rules

| ID | Rule |
|---|---|
| XB-001 | Resources only in `mexicocentral` or `eastus2` |
| XB-002 | Personal data only in `mexicocentral` |
| XB-003 | Resources that hold data must have a `data_classification` tag |
| XB-004 | Storage replication stays in one region (LRS or ZRS) |
| XB-005 | No cross-tenant storage replication |
| XB-006 | No VNet peering |
| XB-007 | Only reviewed resource types |
| XB-008 | The input must be a Terraform plan |

A value missing from the plan is denied, because the gate cannot check it.

## Why a company would want this

A company may promise customers where their data is kept. One changed line of Terraform can break that promise. This check catches it in review.

These rules are company policy, not a legal requirement. Mexico's data protection law (LFPDPPP) does not require data to stay in Mexico. [ADR-004](docs/adr/ADR-004-rules-are-company-policy.md) gives the reasoning, and [legal context](docs/legal-context.md) cites the official text. This is not legal advice.

## Limits

- **The gate trusts the tag.** Personal data tagged `non-personal` passes.
- **It sees only Terraform plans.** Azure Policy, which could block changes made in the portal, is [planned but not built](docs/adr/ADR-002-dual-enforcement-opa-azure-policy.md).
- **It has not been deployed end to end.** Deploying may show problems that a plan does not.
- **State is local.** CI plans but never applies ([ADR-001](docs/adr/ADR-001-local-state-backend.md)).
- **A failed check blocks a merge only if** the GitHub repository requires that check.

## Design note: why the policy reads every module level

In a Terraform plan, the resources of a module are nested under `child_modules`, and modules can call other modules. Every environment here creates its storage, Key Vault, network and logging through modules, so a policy that reads only top-level resources would miss them. This one walks the whole tree.

The fixture [`storage_all_violations_in_module.json`](tests/fixtures/noncompliant/storage_all_violations_in_module.json) tests this: a storage account inside a module with four violations. [`violation_in_nested_module.json`](tests/fixtures/noncompliant/violation_in_nested_module.json) does the same two module levels down.

## Repository layout

- `modules/`: four Terraform modules
- `environments/`: Mexico Central and East US 2
- `policies/`: the OPA rules
- `tests/`: sample plans and the test script
- `docs/`: decision records and legal context

## Author

**Eduardo Ayala Siono** · Mexicali, Mexico · English and Spanish

9+ years of data quality experience. [LinkedIn](https://linkedin.com/in/eduardosiono)

[MIT license](LICENSE)
