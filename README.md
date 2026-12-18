# Microsoft 365 Service Health CLI (PowerShell)

A lightweight, **zero-dependency** PowerShell script to check live **Microsoft 365 Service Health** (Exchange Online, Teams, SharePoint, Entra ID, Intune, etc.) directly from the **Microsoft Graph API**.

Works on **Windows PowerShell 5.1** and **PowerShell 7+** — no Microsoft Graph SDK or external modules required.

---

## Features

- **Zero Dependencies:** Uses native `Invoke-RestMethod` only (no `MgGraph` module install needed).
- **Read-Only Permission:** Requires only `ServiceHealth.Read.All` (Application permission).
- **Monitoring-Friendly Exit Codes:**
  - `0` — All monitored M365 services operational
  - `1` — Active outage, degradation, or advisory detected
  - `2` — Configuration or Graph API error
- **Flexible Output:** Color-coded terminal view, `-OnlyIssues` filter, and `-Json` mode for automation/pipelines.
- **Built-In `-Demo` Mode:** Test immediately without Entra ID credentials.

---

## Quick Start

### 1. Test immediately in Demo Mode
```powershell
.\Get-M365ServiceHealth.ps1 -Demo
```

### 2. Run against your live M365 Tenant
```powershell
.\Get-M365ServiceHealth.ps1 `
  -TenantId "00000000-0000-0000-0000-000000000000" `
  -ClientId "00000000-0000-0000-0000-000000000000" `
  -ClientSecret "your-client-secret-value"
```

Or use environment variables (`TENANT_ID`, `CLIENT_ID`, `CLIENT_SECRET`) and optional switches:
```powershell
# Show only impacted services & active incidents
.\Get-M365ServiceHealth.ps1 -OnlyIssues

# Output JSON for Zabbix / PRTG / pipelines
.\Get-M365ServiceHealth.ps1 -Json
```

---

## Microsoft Entra ID Setup (2 Minutes)

1. Open [Microsoft Entra Admin Center](https://entra.microsoft.com/) → **App registrations** → **+ New registration** (Single tenant).
2. Go to **API permissions** → **+ Add a permission** → **Microsoft Graph** → **Application permissions** *(not Delegated)* → add **`ServiceHealth.Read.All`**.
3. Click **Grant admin consent** until the green checkmark appears.
4. Go to **Certificates & secrets** → **+ New client secret** and copy the **Value** column *(not the Secret ID)*.

---

## Looking for a Widescreen NOC Wallboard?

Already set up `ServiceHealth.Read.All` and want a dedicated dark-mode **NOC / wallboard web dashboard** instead of terminal output?

**[Nightpulse M365 Service Health Live-Ticker](https://nightpulselabs.gumroad.com/l/m365-service-health-ticker)** uses the exact same read-only Entra ID app and adds:

- Widescreen 16:9 / 21:9 dark-mode NOC UI with color-adaptive marquee ticker (Red / Amber / Green)
- Chronological Microsoft engineering timeline & ticket detail modals
- **1-Click Management & Teams Status Report** generator (English & German)
- Local IT shift notes (`notes.json`, no database server required)
- Built-in Graph API diagnostics (`API Check` & `npm run check`)
- Ready-to-run on Windows (`start.bat`), Linux/macOS/Pi (`start.sh`), or Docker (`docker compose up -d`)

[![Nightpulse M365 Service Health Live-Ticker Preview](assets/wallboard-preview.png)](https://nightpulselabs.gumroad.com/l/m365-service-health-ticker)

→ **[Get the Self-Hosted NOC Dashboard on Gumroad ($19 one-time, no subscription)](https://nightpulselabs.gumroad.com/l/m365-service-health-ticker)**

---

## License

MIT License — provided as-is by [Nightpulse Labs](https://nightpulselabs.gumroad.com).
