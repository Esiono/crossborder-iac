# ADR-003: Bootstrap Script Outside Terraform for State Backend

**Date:** 2026-05-28  
**Status:** Accepted  
**Deciders:** Eduardo Siono  

## Context

Terraform requires a state backend before it can run. The standard
Azure state backend uses Azure Blob Storage. This creates a circular
dependency:

- Terraform needs Azure Blob Storage to store state
- Creating Azure Blob Storage with Terraform requires state storage
- Therefore Terraform cannot create its own state backend

Three options exist to resolve this:

**Option A: Manual portal clicks**  
Create the storage account manually via the Azure portal. Not
reproducible, not auditable, not scriptable.

**Option B: Terraform with local state first, then migrate**  
Use local state to create the storage account, then migrate state
to the remote backend. Complex, error-prone, and requires careful
sequencing.

**Option C: Dedicated bootstrap bash script**  
A one-time idempotent bash script using Azure CLI creates the
state backend infrastructure before Terraform runs. Terraform then
uses the remote backend for all subsequent operations.

## Decision

Implement Option C — a dedicated bootstrap script at
`scripts/bootstrap-state-backend.sh`.

Note: The remote backend is not active. The project uses local state
(ADR-001), and nothing in it uses the resources the script creates.

The script is:
- **Idempotent**: safe to run multiple times without creating
  duplicate resources
- **Self-documenting**: comments explain why each resource exists
  and where the state backend is created (West US 2)
- **Provider-aware**: registers required Azure resource providers
  before attempting resource creation
- **Auditable**: lives in version control with full Git history

## Consequences

**Positive:**
- Clean separation: bootstrap infrastructure vs. managed infrastructure
- Reproducible: any engineer can recreate the state backend from scratch
- Transparent: the circular dependency is explicitly documented

**Negative:**
- One piece of infrastructure exists outside Terraform's control
- State backend must be created before onboarding new engineers
- If bootstrap script and Terraform drift, manual reconciliation needed
- The script creates a storage account in West US 2, which is not one of
  the two regions the project's own policy approves (XB-001). The policy
  gate does not see it, because the script uses the Azure CLI and not
  Terraform. Terraform state holds resource names, settings and any secret
  a resource exposes, not application data. A company that applied this
  policy would still have to decide where state may live.

## Implementation Notes

The script is not needed today, because the project uses local state
(ADR-001). Run it once only when moving to the Azure Blob backend, before
`terraform init -migrate-state`. It needs the `TF_STATE_SA_NAME`
environment variable and creates Azure resources that cost money.

It is not part of the normal Terraform workflow and should not be run
again unless the state backend needs to be recreated from scratch. The
header of the script says how to run it.
