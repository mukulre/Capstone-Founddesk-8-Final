# FoundDesk — Campus Lost & Found (v1.0.0)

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

## Initial acceptance
Reset if using a previous browser session. Six items, four unclaimed, two returned; version 1.0.0. Filter Stationery + search Library: F101 only. Clear filters. Register "Blue water bottle", Library, Accessories, 2026-12-28: F107, counts 7/5/2. Refresh preserves record. Mark F107 returned: 7/4/3; undo: 7/5/2. Reset: 6/4/2. Blank fields or invalid calendar date rejected. Six Node tests pass. The health JSON indicates static reachability, not a backend health check.

## GitHub Actions and deployment
Only site/ contents are deployable; tests/ and README stay in Git. Stamp staged version.json with version/build/commit ID, ZIP site contents with index.html at root, compute SHA-256 and publish an Actions artifact. Deploy and roll back using exact artifact. Students author Terraform configuration, AzureRM remote backend, GitHub Actions CI/CD, deployment and SRE scripts. V2 review-due filter and aging summary are deliberately absent — see assignment.

## Deployment (Team 8)
A reviewed merge to `main` runs: validate, package, Terraform plan/apply (remote state, OIDC, lease lock), Blob upload, VM bootstrap, deploy, smoke test. A failed smoke test restores the previous release and fails the job.

Repository or environment variables: AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID, TFSTATE_STORAGE_ACCOUNT, TFSTATE_CONTAINER, ARTIFACT_STORAGE_ACCOUNT, ARTIFACT_CONTAINER, SSH_PUBLIC_KEY, SSH_ALLOWED_CIDR.

## Monitoring
`ssh -N -L 8080:127.0.0.1:80 -L 3000:127.0.0.1:3000 -L 9090:127.0.0.1:9090 labadmin@<VM-IP>`
Grafana: http://localhost:3000 (change the default password at first login). Alerts: http://localhost:9090/alerts

## Recovery
Actions > FoundDesk CI/CD > Run workflow (branch main). `deploy-retained` with a retained ZIP name rolls back or redeploys without rebuilding. `stop-nginx` / `start-nginx` run the outage drill.

## Cleanup (only with trainer approval)
Deallocate the VM when idle, keep evidence, then run a reviewed destroy plan for the Team 8 state only. Never delete the state account, containers or identities.

## Team contributions
| Role | Name | Contribution |
|---|---|---|
| Developer | | |
| IaC engineer | | |
| Pipeline engineer | | |
| SRE | | |
