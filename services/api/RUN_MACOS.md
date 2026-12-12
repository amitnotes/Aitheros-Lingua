# Run the M2 API locally on macOS

Local only. Nothing here uses Azure or any paid service. The API uses a development token secret and an ephemeral pack-signing key, and must not be exposed to the internet.

## 1. Prerequisites

- Python 3.12 or 3.13 (`brew install python@3.13`, or use the python.org installer).
- PostgreSQL 16, either option below. SQLite also works for quick runs, but the tests were recorded on PostgreSQL 16.

### Option A: Homebrew PostgreSQL

```
brew install postgresql@16
brew services start postgresql@16
createuser -s aitheros            # superuser for local dev only
createdb -O aitheros aitheros
```

### Option B: Docker Desktop

```
docker compose -f infra/compose/docker-compose.yml up -d
```

The compose file creates user `aitheros`, password `devonly-change-me`, and database `aitheros` on port 5432. Use Option B's connection string below.

## 2. Python environment

From the repository root:

```
cd services/api
python3 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
```

## 3. Environment

Create a local file that is not committed, for example `services/api/.env.local`:

```
export APP_ENV=development
export DEV_AUTH_SECRET=local-dev-secret-at-least-32-characters-long-0001
# Homebrew PostgreSQL (role aitheros, database aitheros, no password):
export DATABASE_URL="postgresql+psycopg://aitheros@localhost:5432/aitheros"
# Or Docker Desktop:
# export DATABASE_URL="postgresql+psycopg://aitheros:devonly-change-me@localhost:5432/aitheros"
```

Load it with `source .env.local`. Keep `APP_ENV=development`. Production mode refuses to start without Entra ID settings, which is intended.

## 4. Run the tests

```
python -m pytest -q
TEST_DATABASE_URL="$DATABASE_URL" python -m pytest -q
```

The first command uses SQLite. The second runs the same contract tests on PostgreSQL. Expected result on both: 25 passed.

## 5. Run the API

```
uvicorn app.main:create_app --factory --reload --port 8000
```

Check it:

```
curl -s http://127.0.0.1:8000/v1/health
curl -s http://127.0.0.1:8000/v1/courses
```

To call a learner endpoint, mint a development token (expires in one hour):

```
TOKEN=$(python -c "import jwt,datetime as d,os; print(jwt.encode({'sub':'me','exp':d.datetime.now(d.timezone.utc)+d.timedelta(hours=1)}, os.environ['DEV_AUTH_SECRET'], algorithm='HS256'))")
curl -s -X POST http://127.0.0.1:8000/v1/me/reviews \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"event_id":"6f1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","course_id":"master-french","item_id":"lem-etre","rating":"good","occurred_at":"2026-12-12T08:00:00Z","device_id":"7a8b9c0d-1e2f-4a3b-9c8d-7e6f5a4b3c2d","scheduler_version":"client-p0"}'
```

## 6. Reset the local database

Drop and recreate the database, or run the tests, which reset the tables each time. Do not point tests at a database you care about.

## Troubleshooting

- `psycopg` import or connection errors: check `brew services list` or `docker ps`, and confirm the port 5432 connection string.
- `401 unauthenticated`: the token must be signed with the same `DEV_AUTH_SECRET` the server is running with, and must not be expired.
- `production requires ...`: `APP_ENV` is not `development` or `test`.
