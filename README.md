# FoundDesk — Campus Lost & Found (v2.0.0)

Individual capstone project by **mukulre**: application release, Terraform, CI/CD pipeline and SRE monitoring.

Static HTML, CSS and JavaScript demo. No database, npm install or Docker required. Browser-local storage is not a shared production lost-and-found register. Use fictional item descriptions only. Python 3 and Node.js 20+ recommended.

## Run locally
Open CMD or PowerShell in the extracted application folder.
```bat
py -m http.server 8000 --bind 127.0.0.1 --directory site
```
If py is unavailable use python; Linux/macOS use python3. Open http://localhost:8000/. Ctrl+C stops the server. Do not open index.html via file:// because version JSON uses HTTP.
From another terminal:
```bat
node --test tests/items.test.js
curl.exe -f http://localhost:8000/health.json
curl.exe -f http://localhost:8000/version.json
```
Linux/macOS use curl.

## Acceptance checks (v2.0.0)
Press Reset demo first. Version shows 2.0.0 and "Review due" shows 2. Category Stationery, search Library and "Review due only" shows F101 alone. Twelve Node tests pass. `health.json` shows static reachability only.

## Pipeline
A merge to `main` runs: validate, package with SHA-256, Terraform plan/apply, second plan (must show no changes), private Blob upload without overwrite, VM bootstrap, deploy and smoke test. A failed smoke test restores the previous release and fails the job. Pull requests validate and package only.

Repository or environment variables: AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID, TFSTATE_STORAGE_ACCOUNT, TFSTATE_CONTAINER, ARTIFACT_STORAGE_ACCOUNT, ARTIFACT_CONTAINER, SSH_PUBLIC_KEY, SSH_ALLOWED_CIDR.

## Infrastructure
Terraform creates the VNet, subnet, NSG (SSH from the approved CIDR only), NIC, static Standard public IP and Ubuntu 24.04 VM with the supplied user-assigned identity (`RG-B24`, Central India). Remote state uses the AzureRM backend with OIDC, key `founddesk-t08.tfstate`, Blob lease locking and a 5-minute lock timeout.

## Monitoring
`ssh -N -L 8080:127.0.0.1:80 -L 3000:127.0.0.1:3000 -L 9090:127.0.0.1:9090 labadmin@<VM-IP>`

Grafana: http://localhost:3000 (dashboard **FoundDesk SRE**). Targets: http://localhost:9090/classic/targets. Alerts: http://localhost:9090/classic/alerts. All services listen on loopback. `FoundDeskDown` fires when the probe fails for 1 minute; `FoundDeskScrapeMissing` fires when probe data is absent for 1 minute. Configurations are in `monitoring/`.

## Releases and drills
| Activity | Reference |
|---|---|
| v1.0.0 deployed | Run #23, commit `49e44c3` |
| v2.0.0 deployed | Run #25, commit `6ca465c` (PR #12) |
| Failed test blocks change | PR #13, not merged: run #26 failed, then passed after revert |
| Outage and recovery (`FoundDeskDown`) | Completed |
| Rollback to v1.0.0 | Run #31 |
| Redeploy v2.0.0 | Run #32 |

Recovery time (rollback): 01-01-2027 11:37 hrs (IST)

## Issues found and fixed
| Problem | Fix |
|---|---|
| VM size not allowed by policy | Changed to a permitted size (PR #7) |
| `main` held v2 code before the v1 release | Restored v1 `site/` and `tests/` (PR #8) |
| Bootstrap exited early: `cloud-init status --wait` returned non-zero under `set -e` | Status is logged without stopping the script (PR #10) |
| VM used inline monitoring configs | Bootstrap copies `monitoring/` and checks it with `promtool` (PR #11) |

## Recovery
Actions > FoundDesk CI/CD > Run workflow (branch `main`). `deploy-retained` with a retained ZIP name rolls back or redeploys without rebuilding. `stop-nginx` / `start-nginx` run the outage drill.

## Evidence
Screenshots for v1 and v2 are in [`evidence/`](evidence/). Run logs and summaries are in the Actions tab.

## Cleanup 
Deallocate the VM when idle, keep evidence, then run a reviewed destroy plan for this project's state only. Never delete the state account, containers or identities.
