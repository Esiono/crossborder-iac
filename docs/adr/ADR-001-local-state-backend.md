# ADR-001: Local State Backend Instead of Azure Blob Storage

**Date:** 2026-05-28  
**Status:** Accepted  
**Deciders:** Eduardo Siono  

## Context

Terraform records what it has created in a state file. For a team, the usual
place for that file on Azure is a blob container, which also gives state
locking.

During initial setup, every attempt to use the Azure Blob Storage backend
from a personal Microsoft account (live.com) failed with HTTP 403. Methods
attempted:

- Azure CLI login (the default)
- Storage account access key via `ARM_ACCESS_KEY`
- SAS token via the `sas_token` backend parameter
- Explicit RBAC role assignment (Storage Blob Data Contributor)

The cause was not found.

## Decision

Use a local state backend for this reference implementation. The backend
configuration is excluded from version control via `.gitignore`.

This is acceptable here for two reasons:

- One person applies changes, from one machine.
- CI only runs `terraform plan` and never applies.

`scripts/bootstrap-state-backend.sh` stays in the repository for a later
move to the Azure Blob backend. Nothing in this project uses the resources
it creates.

## Consequences

**Positive:**
- Development was not blocked
- Modules, OPA policies and CI work without a remote backend

**Negative:**
- State is not shared — it only exists on a single machine
- No state locking — concurrent applies could corrupt state
- Not suitable for team use without migrating to a remote backend
- CI has no state, so every CI plan shows all resources as new. The policy
  gate still checks the full planned configuration, but CI cannot show what
  would actually change in Azure.

## Migration Path

CI signs in to Azure as a service principal to run `terraform plan`. It uses
OIDC, so no client secret is stored, and the service principal has only the
Reader role. Whether the blob backend works with that service principal has
not been tested. To move to the Azure Blob backend:

1. Create the backend storage with `scripts/bootstrap-state-backend.sh`
2. Assign the `Storage Blob Data Contributor` role on it to the service
   principal
3. Add a `backend.tf` that uses the `azurerm` backend, signing in with OIDC
   and Microsoft Entra ID (`use_oidc`, `use_azuread_auth`)
4. Run `terraform init -migrate-state`
