---
title: M365 Service Health CLI
subtitle: User Manual
version: v1.0.0
lang: en
brand: Nightpulse Labs
date: 2026-12-21
footer: Nightpulse Labs · M365 Service Health CLI User Manual
description: Complete user manual for the free, zero-dependency PowerShell CLI to query live Microsoft 365 Service Health directly from the Microsoft Graph API.
---

# 1. Overview & Features

**M365 Service Health CLI** (`Get-M365ServiceHealth.ps1`) is a free, MIT-licensed, zero-dependency PowerShell script that queries live Microsoft 365 Service Health (Exchange Online, Microsoft Teams, SharePoint Online, Entra ID, Intune, etc.) directly from the Microsoft Graph API.

## Key Capabilities

- **Zero External Modules:** Uses native `Invoke-RestMethod` only — no `Microsoft.Graph` PowerShell SDK installation required.
- **Cross-Version PowerShell:** Compatible with both **Windows PowerShell 5.1** and **PowerShell 7+**.
- **Read-Only Least Privilege:** Requires strictly `ServiceHealth.Read.All` (Application permission).
- **Monitoring-Ready Exit Codes:** Returns deterministic exit codes (`0` OK, `1` Issue detected, `2` Error) for PRTG, Zabbix, Nagios, or scheduled checks.
- **Flexible Output:** Color-coded terminal summary, `-OnlyIssues` filtering, `-Json` machine output, and an instant `-Demo` mode.

---

# 2. Requirements, Architecture & Security

| Component | Requirement | Notes |
| --- | --- | --- |
| PowerShell | Windows PowerShell 5.1 or PowerShell 7+ | No external modules needed |
| Entra ID Permission | `ServiceHealth.Read.All` (Application) | Read-only + Admin Consent |
| Outbound Network | HTTPS (`443`) to `login.microsoftonline.com` & `graph.microsoft.com` | Standard OAuth2 client credentials flow |

## Security Architecture

- **Read-Only Scope:** Cannot modify tenant settings or read user data.
- **Environment Variable Support:** Credentials can be supplied via `$env:TENANT_ID`, `$env:CLIENT_ID`, and `$env:CLIENT_SECRET` so secrets never appear in command-line history.
- **Zero Telemetry:** Communicates exclusively with Microsoft Entra ID and Microsoft Graph.

---

# 3. Step-by-Step Installation

1. Clone or download the repository to a local folder, e.g. `C:\Tools\m365-service-health-cli`.
2. Verify immediately in Demo Mode:
   ```powershell
   .\Get-M365ServiceHealth.ps1 -Demo
   ```
3. Set up a read-only App Registration in **Microsoft Entra Admin Center** (`entra.microsoft.com`):
   - **App registrations → + New registration** (Single tenant).
   - **API permissions → Microsoft Graph → Application permissions** → add **`ServiceHealth.Read.All`** → click **Grant admin consent**.
   - **Certificates & secrets → + New client secret** → copy the **Value** column (not the Secret ID).

---

# 4. Configuration & Parameters

| Parameter / Env Var | Required | Description |
| --- | --- | --- |
| `-TenantId` / `TENANT_ID` | Live mode | Microsoft Entra ID Directory (tenant) ID |
| `-ClientId` / `CLIENT_ID` | Live mode | Microsoft Entra ID Application (client) ID |
| `-ClientSecret` / `CLIENT_SECRET` | Live mode | Client Secret **Value** |
| `-OnlyIssues` | Optional | Prints only degraded services and active incidents |
| `-Json` | Optional | Outputs structured JSON for pipelines and monitoring agents |
| `-Demo` | Optional | Runs an offline simulation without Entra ID credentials |

## Exit Codes

| Code | Meaning |
| --- | --- |
| `0` | All monitored M365 services are operational |
| `1` | Active outage, service degradation, or advisory detected |
| `2` | Missing configuration, authentication failure, or Graph API error |

---

# 5. Operation & Practical Workflows

```powershell
# Recommended: pass credentials via environment variables
$env:TENANT_ID     = "00000000-0000-0000-0000-000000000000"
$env:CLIENT_ID     = "00000000-0000-0000-0000-000000000000"
$env:CLIENT_SECRET = "your-secret-value"

# Full status overview
.\Get-M365ServiceHealth.ps1

# Show only active incidents
.\Get-M365ServiceHealth.ps1 -OnlyIssues

# JSON output for Zabbix / PRTG / CI pipelines
.\Get-M365ServiceHealth.ps1 -Json
```

> [!TIP]
> Need a widescreen dark-mode NOC wallboard with marquee ticker, shift notes, and 1-click Management Reports? **Nightpulse M365 Service Health Live-Ticker** uses the exact same read-only Entra ID App Registration.

---

# 6. Maintenance, Updates & Backup

- No persistent local state or database is created; simply pull the latest script version via `git pull` or download the latest release.
- Track your Entra ID Client Secret expiration date and rotate the secret before it expires.

---

# 7. Troubleshooting & FAQ

| Issue | Cause & Solution |
| --- | --- |
| Script execution disabled by PowerShell | Run `powershell -ExecutionPolicy Bypass -File .\Get-M365ServiceHealth.ps1 -Demo`. |
| `AADSTS7000215` | Secret ID was pasted instead of **Secret Value**. Copy the Value column in Entra ID. |
| `HTTP 403 Forbidden` | `ServiceHealth.Read.All` was added as Delegated instead of Application, or Admin Consent is missing. |
| `AADSTS7000222` | Client Secret expired — generate a new secret in Entra ID. |

---

## License

MIT License — provided as-is by **Nightpulse Labs** (`info@nightpulselabs.com`).
