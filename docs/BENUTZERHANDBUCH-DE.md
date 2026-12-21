---
title: M365 Service Health CLI
subtitle: Benutzerhandbuch
version: v1.0.0
lang: de
brand: Nightpulse Labs
date: 2026-12-21
footer: Nightpulse Labs · M365 Service Health CLI Benutzerhandbuch
description: Vollständiges Benutzerhandbuch für das kostenlose, dependency-freie PowerShell-Skript zur Live-Abfrage der Microsoft-365-Dienstintegrität über die Microsoft Graph API.
---

# 1. Überblick & Funktionsumfang

**M365 Service Health CLI** (`Get-M365ServiceHealth.ps1`) ist ein kostenloses, MIT-lizenziertes und vollständig dependency-freies PowerShell-Skript zur Abfrage der aktuellen Microsoft-365-Dienstintegrität (Exchange Online, Teams, SharePoint, Entra ID, Intune usw.) direkt über die Microsoft Graph API.

## Funktionsumfang

- **Null externe Module:** Nutzt ausschließlich natives `Invoke-RestMethod` — kein `Microsoft.Graph`-SDK erforderlich.
- **Kompatibel mit PowerShell 5.1 & 7+:** Läuft auf allen modernen Windows-Systemen sowie unter PowerShell Core.
- **Least Privilege (Read-Only):** Benötigt nur die reine Leseberechtigung `ServiceHealth.Read.All` (Application).
- **Monitoring-fähige Exit-Codes:** Liefert eindeutige Rückgabewerte (`0` OK, `1` Störung erkannt, `2` Fehler) für PRTG, Zabbix, Nagios oder geplante Skripte.
- **Flexible Ausgabe:** Farbcodierte Terminal-Ansicht, `-OnlyIssues`-Filter, `-Json`-Ausgabe und sofortiger `-Demo`-Modus.

---

# 2. Voraussetzungen, Architektur & Sicherheit

| Komponente | Anforderung | Hinweis |
| --- | --- | --- |
| PowerShell | Windows PowerShell 5.1 oder PowerShell 7+ | Keine externen Module nötig |
| Entra-ID-Recht | `ServiceHealth.Read.All` (Anwendung) | Read-Only + Administratorzustimmung |
| Ausgehendes Netzwerk | HTTPS (`443`) zu `login.microsoftonline.com` & `graph.microsoft.com` | Standard-OAuth2-Client-Credentials-Flow |

## Sicherheitsarchitektur

- **Reiner Lesezugriff:** Kann keine Mandanteneinstellungen ändern und keine Benutzerdaten lesen.
- **Umgebungsvariablen-Unterstützung:** Zugangsdaten können über `$env:TENANT_ID`, `$env:CLIENT_ID` und `$env:CLIENT_SECRET` übergeben werden, sodass keine Secrets in der Shell-Historie erscheinen.
- **Zero Telemetry:** Kommuniziert ausschließlich mit Microsoft Entra ID und Microsoft Graph.

---

# 3. Schritt-für-Schritt-Installation

1. Repository in einen lokalen Ordner klonen oder entpacken, z. B. `C:\Tools\m365-service-health-cli`.
2. Sofort im Demo-Modus testen:
   ```powershell
   .\Get-M365ServiceHealth.ps1 -Demo
   ```
3. Read-Only App-Registrierung im **Microsoft Entra Admin Center** (`entra.microsoft.com`) anlegen:
   - **App-Registrierungen → + Neue Registrierung** (Single Tenant).
   - **API-Berechtigungen → Microsoft Graph → Anwendungsberechtigungen** → **`ServiceHealth.Read.All`** hinzufügen → **Administratorzustimmung erteilen**.
   - **Zertifikate & Geheimnisse → + Neuer geheimer Clientschlüssel** → Spalte **Wert** kopieren (nicht die Geheime ID).

---

# 4. Konfiguration & Parameter

| Parameter / Env-Variable | Erforderlich | Beschreibung |
| --- | --- | --- |
| `-TenantId` / `TENANT_ID` | Live-Modus | Microsoft-Entra-ID-Verzeichnis-ID (Mandant) |
| `-ClientId` / `CLIENT_ID` | Live-Modus | Microsoft-Entra-ID-Anwendungs-ID (Client) |
| `-ClientSecret` / `CLIENT_SECRET` | Live-Modus | Client-Secret **Wert** |
| `-OnlyIssues` | Optional | Zeigt nur gestörte Dienste und aktive Vorfälle an |
| `-Json` | Optional | Gibt maschinenlesbares JSON für Pipelines & Monitoring aus |
| `-Demo` | Optional | Startet eine Offline-Simulation ohne Entra-ID-Zugangsdaten |

## Exit-Codes

| Code | Bedeutung |
| --- | --- |
| `0` | Alle überwachten M365-Dienste laufen fehlerfrei |
| `1` | Aktiver Ausfall, Beeinträchtigung oder Hinweis erkannt |
| `2` | Konfigurations-, Authentifizierungs- oder Graph-API-Fehler |

---

# 5. Bedienung & Praxisbeispiele

```powershell
# Empfohlen: Zugangsdaten über Umgebungsvariablen setzen
$env:TENANT_ID     = "00000000-0000-0000-0000-000000000000"
$env:CLIENT_ID     = "00000000-0000-0000-0000-000000000000"
$env:CLIENT_SECRET = "dein-secret-wert"

# Vollständige Übersicht
.\Get-M365ServiceHealth.ps1

# Nur aktive Störungen anzeigen
.\Get-M365ServiceHealth.ps1 -OnlyIssues

# JSON-Ausgabe für Zabbix / PRTG / Pipelines
.\Get-M365ServiceHealth.ps1 -Json
```

> [!TIP]
> Du möchtest ein Widescreen-NOC-Wallboard mit Laufband-Ticker, Schichtnotizen und 1-Klick-Management-Reports? **Nightpulse M365 Service Health Live-Ticker** nutzt exakt dieselbe Read-Only-App-Registrierung.

---

# 6. Wartung, Updates & Backup

- Es werden keine lokalen Statusdaten gespeichert; Updates erfolgen einfach per `git pull` oder Download der aktuellen Version.
- Ablaufdatum des Entra-ID-Client-Secrets im Blick behalten und rechtzeitig rotieren.

---

# 7. Troubleshooting & FAQ

| Problem | Ursache & Lösung |
| --- | --- |
| Skriptausführung durch PowerShell blockiert | Ausführen mit `powershell -ExecutionPolicy Bypass -File .\Get-M365ServiceHealth.ps1 -Demo`. |
| `AADSTS7000215` | Secret-ID statt **Secret-Wert** eingetragen. In Entra ID die Spalte **Wert** kopieren. |
| `HTTP 403 Forbidden` | `ServiceHealth.Read.All` wurde als Delegiert statt Anwendung vergeben oder die Admin-Zustimmung fehlt. |
| `AADSTS7000222` | Client-Secret ist abgelaufen — neues Secret in Entra ID anlegen. |

---

## Lizenz

MIT-Lizenz — bereitgestellt As-Is durch **Nightpulse Labs** (`info@nightpulselabs.com`).
