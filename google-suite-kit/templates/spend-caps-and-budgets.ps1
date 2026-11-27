<#
.SYNOPSIS
  Parameterized GCP Billing Budgets & Service Guardrails inspection template.
#>
param(
    [Parameter(Mandatory = $true)][string]$BillingAccountId,
    [Parameter(Mandatory = $true)][string]$ProjectId,
    [string]$GcloudCmd = "gcloud"
)

$ErrorActionPreference = "Stop"

Write-Output "=== 1. Active Billing Links ==="
& $GcloudCmd billing projects list --billing-account=$BillingAccountId --limit=20 --format="table(projectId,billingEnabled)" --quiet

Write-Output "=== 2. Existing Budgets on $BillingAccountId ==="
& $GcloudCmd billing budgets list --billing-account=$BillingAccountId --limit=30 --format="table(displayName,amount.specifiedAmount.units,amount.specifiedAmount.currencyCode)" --quiet

Write-Output "=== 3. Enabled AI / Cloud Run / Workspace APIs on $ProjectId ==="
& $GcloudCmd services list --enabled --project=$ProjectId --filter="config.name:(generativelanguage.googleapis.com,aiplatform.googleapis.com,run.googleapis.com,compute.googleapis.com,drive.googleapis.com,gmail.googleapis.com)" --format="value(config.name)" --limit=30 --quiet
