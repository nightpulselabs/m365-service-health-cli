<#
.SYNOPSIS
    Zero-dependency PowerShell CLI to check Microsoft 365 Service Health via Microsoft Graph API.

.DESCRIPTION
    Queries Microsoft Graph (/v1.0/admin/serviceAnnouncement/healthOverviews and /issues)
    using an Entra ID App Registration with read-only Application permission "ServiceHealth.Read.All".
    Works on Windows PowerShell 5.1 and PowerShell 7+ without external modules.

    Exit codes (useful for monitoring / scheduled checks):
      0 = All services operational
      1 = Active outage, degradation, or advisory detected
      2 = Configuration or API error

.PARAMETER TenantId
    Entra ID Directory (Tenant) ID or domain. Falls back to $env:TENANT_ID.

.PARAMETER ClientId
    Entra ID Application (Client) ID. Falls back to $env:CLIENT_ID.

.PARAMETER ClientSecret
    Entra ID Client Secret VALUE (not Secret ID). Falls back to $env:CLIENT_SECRET.

.PARAMETER OnlyIssues
    Show only services that are not operational and active incidents.

.PARAMETER Json
    Output structured JSON instead of formatted console tables.

.PARAMETER Demo
    Run with realistic simulated outage data (no Entra ID credentials required).

.EXAMPLE
    .\Get-M365ServiceHealth.ps1 -Demo

.EXAMPLE
    .\Get-M365ServiceHealth.ps1 -TenantId "<guid>" -ClientId "<guid>" -ClientSecret "<secret>" -OnlyIssues

.NOTES
    Author:  Nightpulse Labs (https://nightpulselabs.gumroad.com)
    License: MIT
#>

[CmdletBinding()]
param(
    [string]$TenantId     = $env:TENANT_ID,
    [string]$ClientId     = $env:CLIENT_ID,
    [string]$ClientSecret = $env:CLIENT_SECRET,
    [switch]$OnlyIssues,
    [switch]$Json,
    [switch]$Demo
)

$ErrorActionPreference = 'Stop'

# Ensure TLS 1.2 on Windows PowerShell 5.1
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch { }

function Get-DemoHealthPayload {
    $now = (Get-Date).ToUniversalTime()
    return @{
        Mode       = 'Demo'
        Timestamp  = $now.ToString('o')
        Overviews  = @(
            [PSCustomObject]@{ Service = 'Exchange Online';             Status = 'serviceInterruption' }
            [PSCustomObject]@{ Service = 'Microsoft Teams';             Status = 'serviceDegradation' }
            [PSCustomObject]@{ Service = 'Microsoft 365 suite';         Status = 'serviceDegradation' }
            [PSCustomObject]@{ Service = 'SharePoint Online';           Status = 'investigating' }
            [PSCustomObject]@{ Service = 'Identity Service';            Status = 'investigating' }
            [PSCustomObject]@{ Service = 'Microsoft 365 Apps';          Status = 'serviceOperational' }
            [PSCustomObject]@{ Service = 'Microsoft Intune';            Status = 'serviceOperational' }
            [PSCustomObject]@{ Service = 'OneDrive for Business';       Status = 'serviceOperational' }
        )
        Issues = @(
            [PSCustomObject]@{
                Id             = 'EX1058141'
                Service        = 'Exchange Online'
                Classification = 'incident'
                Status         = 'serviceInterruption'
                LastModified   = $now.AddMinutes(-8).ToString('yyyy-MM-dd HH:mm') + ' UTC'
                Title          = 'Delayed mail delivery and intermittent Outlook connection drops'
            }
            [PSCustomObject]@{
                Id             = 'TM1058220'
                Service        = 'Microsoft Teams'
                Classification = 'incident'
                Status         = 'serviceDegradation'
                LastModified   = $now.AddMinutes(-25).ToString('yyyy-MM-dd HH:mm') + ' UTC'
                Title          = 'Delayed chat message delivery and intermittent meeting join retries'
            }
            [PSCustomObject]@{
                Id             = 'SP1058190'
                Service        = 'SharePoint Online'
                Classification = 'advisory'
                Status         = 'investigating'
                LastModified   = $now.AddMinutes(-45).ToString('yyyy-MM-dd HH:mm') + ' UTC'
                Title          = 'Reduced throughput for large file synchronization'
            }
        )
    }
}

function Get-LiveHealthPayload {
    param(
        [string]$Tenant,
        [string]$Client,
        [string]$Secret
    )

    if (-not $Tenant -or -not $Client -or -not $Secret) {
        throw 'Missing credentials. Pass -TenantId, -ClientId, -ClientSecret (or set TENANT_ID, CLIENT_ID, CLIENT_SECRET env vars), or run with -Demo.'
    }

    # 1. Acquire OAuth2 access token via Client Credentials Grant
    $tokenUri = "https://login.microsoftonline.com/$([Uri]::EscapeDataString($Tenant.Trim()))/oauth2/v2.0/token"
    $tokenBody = @{
        client_id     = $Client.Trim()
        client_secret = $Secret.Trim()
        scope         = 'https://graph.microsoft.com/.default'
        grant_type    = 'client_credentials'
    }

    try {
        $tokenResp = Invoke-RestMethod -Method Post -Uri $tokenUri -Body $tokenBody -ContentType 'application/x-www-form-urlencoded'
    } catch {
        $msg = $_.Exception.Message
        if ($msg -match 'AADSTS7000215') {
            throw 'OAuth2 failed (AADSTS7000215): Invalid client secret. Make sure you copied the Secret VALUE, not the Secret ID.'
        }
        throw "OAuth2 token request failed: $msg"
    }

    $headers = @{ Authorization = "Bearer $($tokenResp.access_token)" }

    # 2. Fetch Service Health Overviews & Active Issues
    try {
        $ovResp  = Invoke-RestMethod -Method Get -Uri 'https://graph.microsoft.com/v1.0/admin/serviceAnnouncement/healthOverviews' -Headers $headers
        $issResp = Invoke-RestMethod -Method Get -Uri 'https://graph.microsoft.com/v1.0/admin/serviceAnnouncement/issues?$top=50&$orderby=lastModifiedDateTime desc' -Headers $headers
    } catch {
        $msg = $_.Exception.Message
        if ($msg -match '403') {
            throw 'Microsoft Graph returned 403 Forbidden. Ensure Application permission "ServiceHealth.Read.All" is added AND Admin Consent is granted.'
        }
        throw "Microsoft Graph request failed: $msg"
    }

    $resolvedSet = @('serviceRestored', 'resolved', 'falsePositive', 'postIncidentReviewPublished')

    $overviews = @($ovResp.value | ForEach-Object {
        [PSCustomObject]@{
            Service = $_.service
            Status  = $_.status
        }
    } | Sort-Object Service)

    $activeIssues = @($issResp.value | Where-Object {
        ($_.isResolved -ne $true) -and ($resolvedSet -notcontains $_.status)
    } | ForEach-Object {
        $dt = ''
        if ($_.lastModifiedDateTime) {
            $dt = ([DateTime]::Parse($_.lastModifiedDateTime).ToUniversalTime().ToString('yyyy-MM-dd HH:mm') + ' UTC')
        }
        [PSCustomObject]@{
            Id             = $_.id
            Service        = $_.service
            Classification = $_.classification
            Status         = $_.status
            LastModified   = $dt
            Title          = $_.title
        }
    })

    return @{
        Mode      = 'Live'
        Timestamp = (Get-Date).ToUniversalTime().ToString('o')
        Overviews = $overviews
        Issues    = $activeIssues
    }
}

try {
    if ($Demo) {
        $payload = Get-DemoHealthPayload
    } else {
        $payload = Get-LiveHealthPayload -Tenant $TenantId -Client $ClientId -Secret $ClientSecret
    }
} catch {
    if ($Json) {
        [PSCustomObject]@{ error = $_.Exception.Message } | ConvertTo-Json -Depth 4
    } else {
        Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    }
    exit 2
}

$nonOperational = @($payload.Overviews | Where-Object { $_.Status -ne 'serviceOperational' })
$displayOverviews = if ($OnlyIssues) { $nonOperational } else { $payload.Overviews }
$hasProblems = ($nonOperational.Count -gt 0) -or ($payload.Issues.Count -gt 0)

if ($Json) {
    [PSCustomObject]@{
        mode           = $payload.Mode
        timestamp      = $payload.Timestamp
        healthy        = (-not $hasProblems)
        servicesTotal  = $payload.Overviews.Count
        servicesIssues = $nonOperational.Count
        activeIssues   = $payload.Issues.Count
        services       = $displayOverviews
        issues         = $payload.Issues
    } | ConvertTo-Json -Depth 5
    if ($hasProblems) { exit 1 } else { exit 0 }
}

# Console Table Output
Write-Host ""
Write-Host "======================================================================" -ForegroundColor DarkCyan
Write-Host "  NIGHTPULSE — Microsoft 365 Service Health CLI ($($payload.Mode) Mode)" -ForegroundColor Cyan
Write-Host "  Checked: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray
Write-Host "======================================================================" -ForegroundColor DarkCyan

if ($displayOverviews.Count -eq 0) {
    Write-Host "  [OK] All $($payload.Overviews.Count) monitored Microsoft 365 services are operational." -ForegroundColor Green
} else {
    Write-Host ""
    Write-Host "  SERVICE STATUS ($($nonOperational.Count) impacted / $($payload.Overviews.Count) total)" -ForegroundColor White
    Write-Host "  ------------------------------------------------------------------" -ForegroundColor DarkGray
    foreach ($svc in $displayOverviews) {
        $color = 'Green'
        $tag   = 'OK          '
        if ($svc.Status -eq 'serviceInterruption') {
            $color = 'Red'
            $tag   = 'OUTAGE      '
        } elseif ($svc.Status -eq 'serviceDegradation' -or $svc.Status -eq 'extendedRecovery') {
            $color = 'Yellow'
            $tag   = 'DEGRADED    '
        } elseif ($svc.Status -ne 'serviceOperational') {
            $color = 'DarkYellow'
            $tag   = 'ADVISORY    '
        }
        Write-Host ("  [{0}] {1,-34} ({2})" -f $tag, $svc.Service, $svc.Status) -ForegroundColor $color
    }
}

if ($payload.Issues.Count -gt 0) {
    Write-Host ""
    Write-Host "  ACTIVE INCIDENTS & ADVISORIES ($($payload.Issues.Count))" -ForegroundColor White
    Write-Host "  ------------------------------------------------------------------" -ForegroundColor DarkGray
    foreach ($iss in $payload.Issues) {
        $c = if ($iss.Status -eq 'serviceInterruption') { 'Red' } elseif ($iss.Status -eq 'serviceDegradation') { 'Yellow' } else { 'Cyan' }
        Write-Host ("  [{0}] {1} | {2} ({3})" -f $iss.Id, $iss.Service, $iss.Status, $iss.LastModified) -ForegroundColor $c
        Write-Host ("      {0}" -f $iss.Title) -ForegroundColor Gray
    }
}

Write-Host ""
if ($hasProblems) { exit 1 } else { exit 0 }
