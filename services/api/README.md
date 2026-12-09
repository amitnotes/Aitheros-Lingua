# Aitheros Lingua API (M2)

FastAPI service: courses, signed content packs, idempotent review writes with FSRS scheduling, and sync.

## Run the tests

From `services/api`, with the pinned requirements installed (`pip install -r requirements.txt`):

```
python -m pytest -q                       # SQLite (default)
TEST_DATABASE_URL="postgresql+psycopg://USER:PASS@localhost:5432/DB" python -m pytest -q   # PostgreSQL
```

The last recorded run: 25 passed on SQLite and 25 passed on PostgreSQL 16 (local cluster, build host).

## Regenerate FSRS golden vectors

Only when the pinned `fsrs` version changes. Review the diff afterwards:

```
python tests/golden/generate_fsrs_vectors.py
```

## Not in M2

- Azure hosting, Key Vault, Blob storage and Entra ID token verification: designed in `docs/adr/0004-azure-hosting-and-m2-backend.md`, not provisioned. Production startup fails closed without the auth and key settings.
- Coach, voice, billing and sound lab: feature flags are off and no routes exist.
- Alembic migrations: the schema is created from SQLAlchemy metadata. Migrations come before the first real deployment.
