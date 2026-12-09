# ADR 0004: Azure hosting and the M2 backend

Status: accepted for design. Owner chose Azure on 9 Dec 2026. No Azure resource is provisioned, and no paid call has been made. Provisioning needs a subscription, approved credentials and a budget.

## Context

M2 needs FastAPI, PostgreSQL, authentication, signed content packs, sync, and FSRS with golden tests (PRD, TECHNICAL_SPEC). The owner already uses Azure for French TTS and pronunciation assessment, and Azure has India regions.

## Decision

Target Azure services. Each is a replaceable adapter behind the code's own interfaces.

| Need | Azure service (planned) | In code now |
|---|---|---|
| API hosting | Azure Container Apps (India region) | Dockerless FastAPI app, runs under uvicorn |
| Database | Azure Database for PostgreSQL Flexible Server | SQLAlchemy; tested on PostgreSQL 16 locally |
| Auth | Microsoft Entra ID (or a B2C tenant), tokens verified against JWKS | Bearer verifier interface. Dev HS256 only in development and test. Production fails closed without AUTH_ISSUER, AUTH_AUDIENCE and AUTH_JWKS_URL. JWKS verification is not written yet. |
| Pack storage | Azure Blob Storage with private access and short-lived SAS links | Manifests are served with signatures. download_url is null. |
| Secrets | Azure Key Vault | Settings from environment only. No secrets in the repo. |
| Pack signing | Ed25519 key held outside the repo (Key Vault in production) | Signing in code; production refuses to start without the key. |
| Observability | Application Insights or Langfuse (later) | request_id on every response. No raw user content in logs. |

## Scheduling

FSRS is the pinned `fsrs` 6.3.4 library (MIT), with fuzzing disabled so replay is deterministic. Each learner item's state is rebuilt from its full event history in effective-time order. Golden vectors in `services/api/tests/golden/fsrs_vectors.json` record the expected outputs. These are regression vectors for the server only. The Dart client still uses the P0 scheduler, so client and server disagree until the client implements FSRS or the server switches to P0. The scheduler_version field makes this explicit. The owner should decide this before M3.

## Consequences

- Nothing in M2 incurs cost until Azure is provisioned.
- Migrations are not written yet. Alembic is pinned, but the schema is created from metadata for now.
