# Azure deployment plan for M2 (prepared, NOT provisioned)

Do not run any step until the owner confirms (1) a monthly budget cap and (2) an approved access method. Use `az login` interactively, or a service principal scoped to one resource group with its secret kept in Key Vault. Never put keys in chat or in the repo.

## Budget guard (first step)
- Create a resource group `rg-aitheros-m2-india` in `centralindia`.
- Create an Azure Cost Management budget on the subscription with the approved cap, and email alerts at 50%, 80% and 100%.

## Resources (smallest tiers)
| Resource | Purpose | Notes |
|---|---|---|
| Azure Database for PostgreSQL Flexible Server 16, Burstable B1ms | learner data | Public access off; allow only the Container Apps environment. Backups 7 days. |
| Azure Container Registry, Basic | API image | Admin user disabled; pull via managed identity. |
| Azure Container Apps environment + app | the API, min 0, max 1 replica | Ingress HTTPS only. |
| Azure Key Vault | DB password, pack signing key, dev secrets | RBAC mode; the app's managed identity gets get-secret only. |
| Log Analytics workspace (30-day retention) | logs | Request IDs only; no raw learner content. |

## Configuration the app needs in Azure
- `APP_ENV=production` (startup refuses without Entra ID settings). M2 has no Entra tenant yet, so the production deploy will fail closed. Options to decide with the owner: create an Entra app registration (free), or deploy as `APP_ENV=development` for a private test only, behind no public ingress.
- `DATABASE_URL` from Key Vault; `PACK_SIGNING_PRIVATE_KEY_B64` from Key Vault; `PACK_PUBLIC_KEY_B64` published to the app.

## Steps when approved
1. Budget and resource group.
2. Key Vault, Postgres, Container Registry.
3. Build and push the image (`services/api/Dockerfile`).
4. Container App with managed identity and Key Vault references.
5. Smoke test `GET /v1/health` and `GET /v1/courses`; report cost to date.
