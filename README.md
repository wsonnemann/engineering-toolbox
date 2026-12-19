# Enterprise Toolbox

Reusable, **read-only by default** PowerShell reporting and auditing scripts for Microsoft 365, Teams Phone, Exchange Online, Entra ID, Microsoft Graph, and service monitoring.

**Included:** 19 runnable scripts plus one shared Graph helper. Seven scripts are preserved from the provided source archive; the remainder are new starter implementations. **They have not been executed against a live tenant.** Review and test in a development tenant before use.

## Layout

- `microsoft-365/exchange-online/`: Exchange Online inventory, trace, delegation reporting.
- `microsoft-365/teams-phone/`: voice, queue, policy and auto-attendant reporting.
- `identity-access/entra-id/`: users, guests, directory roles and Conditional Access inventory.
- `identity-access/microsoft-graph/`: apps, licensing, and local membership snapshot comparison.
- `monitoring/`: service issues and credential expiration.
- `shared/`: Microsoft Graph authentication, pagination and CSV helpers.
- `docs/script-catalog.md`: full script list.
- `output/`: generated files, ignored by Git.

## Prerequisites

PowerShell 7 recommended. Install only the modules needed for your chosen script:

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
Install-Module ExchangeOnlineManagement -Scope CurrentUser
Install-Module MicrosoftTeams -Scope CurrentUser
```

Graph scripts use delegated Microsoft Graph permissions and may require administrator consent, appropriate directory roles, and/or licensing. The scope required by each script is listed in its header. **Do not grant broad Graph scopes simply to run every report.** `-SkipConnect` uses an existing session and does not elevate its permissions.

## Examples

```powershell
./identity-access/entra-id/guest-user-audit.ps1
./identity-access/microsoft-graph/app-registration-audit.ps1
./monitoring/app-credential-expiration.ps1 -Days 45
./microsoft-365/teams-phone/auto-attendant-report.ps1
./identity-access/microsoft-graph/group-membership-diff.ps1 -BeforePath ./before.csv -AfterPath ./after.csv
```

Some Microsoft Graph endpoints may return access denied, incomplete data, or licensing-dependent properties even with an authenticated session. The stale-account report exposes timestamps, **not** a definitive stale-account decision. The privileged-role report lists **active directory role assignments**, not PIM eligible assignments. The license report outputs SKU IDs, not friendly product names. The application report does not inventory OAuth consent grants. The service health report is a current issues inventory, not an alerting service.

## Security and publication

No sample tenant credentials or real organization identifiers are included in newly created scripts. The original seven scripts were preserved, not security-audited. Do not publish employer-owned code without authorization. Validate exported CSVs before sharing: user identities and configuration details may be sensitive. `.gitignore` excludes output and common secret file types, but cannot replace a secret scanner or code review.

## Licensing

MIT license. Replace the copyright attribution with your preferred name before publication. Confirm you have the rights to license all included files.

## Status

Starter portfolio release. No live tenant validation, automated integration tests, or production support guarantees. See `docs/script-catalog.md`.
