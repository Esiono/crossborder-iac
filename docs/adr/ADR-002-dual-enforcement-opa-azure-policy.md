# ADR-002: Dual Enforcement — OPA in CI + Azure Policy at Runtime

**Date:** 2026-05-28  
**Status:** Accepted. The OPA layer is implemented. The Azure Policy layer is not built.  
**Deciders:** Eduardo Siono  

## Context

The project's data-placement policy (see [docs/legal-context.md](../legal-context.md))
is only useful if it holds for every change, not only for changes that go
through a pull request. Three enforcement options exist:

**Option A: OPA in CI only**  
Run Conftest against `terraform plan` output on every pull request.
Violations block the PR before merge.

**Option B: Azure Policy only**  
Deploy Azure Policy definitions that deny non-compliant resource
configurations at the Azure control plane level.

**Option C: Both layers (defense in depth)**  
OPA in CI catches violations at PR time. Azure Policy catches drift
from any source — Portal clicks, ARM templates, other IaC tools, or
misconfigured pipelines that bypass the CI workflow.

## Decision

Implement both layers (Option C).

OPA in CI provides fast feedback to engineers — violations appear in
the pull request before merge, not after deployment. Azure Policy
provides runtime enforcement that cannot be bypassed regardless of
how a resource is created.

Both layers would enforce the same company rules and cite the same rule IDs
(XB-001 and the rest), so a rule can be traced from the written policy to
the CI check and to the runtime check.

## Consequences

**Positive:**
- CI layer: engineers see violations in seconds, not minutes
- Runtime layer: catches drift from Portal, ARM, or other tools
- Dual audit trail: both CI logs and Azure Policy compliance reports
- Defense in depth: one layer failing does not remove all protection

**Negative:**
- Two policy systems to maintain — OPA Rego and Azure Policy JSON
- Risk of drift between the two layers if not kept in sync
- Azure Policy deployment requires elevated permissions

## Implementation Notes

OPA policies live in `policies/` and are evaluated by Conftest in
`.github/workflows/terraform-compliance.yml`.

Azure Policy is not implemented. Today nothing in this repository stops a
change made outside Terraform, for example in the Azure portal. When the
second layer is built, its assignments will be deployed with Terraform and
named after the same rule IDs as the OPA rules.
