<h1 align="center">Technical Details — FinanceManagerAPI</h1>

<p align="center">Language: <strong>English</strong> · <a href="detalhes.md">Português (BR)</a></p>

---

Technical deep dive into the project. For an overview, how to run, routes and business rules, see the [`README.md`](../README.md).

## Table of Contents

[Alembic commands](#alembic-commands-migrations) · [Environment variables](#full-environment-variables) · [Tests](#tests) · [Full API examples](#full-api-examples-curl) · [Project structure](#project-structure) · [Technical decisions](#technical-decisions-adr) · [Frontend note](#frontend-note) · [Deploy](#deploy-details)

---

## Alembic commands (migrations)

| Command | Description |
|---|---|
| `alembic upgrade head` | Applies pending migrations |
| `alembic current` | Shows the applied revision |
| `alembic history` | Lists the history |
| `alembic revision --autogenerate -m "descricao"` | Creates a new revision from the models |
| `alembic downgrade -1` | Rolls back the last migration |

> [!TIP]
> The schema comes from migrations, not from `create_all`. When running locally, run `alembic upgrade head` from the root (where `alembic.ini` is). Uvicorn runs from inside `src/`. In Docker Compose, migrations are applied automatically when the API starts.
>
> On Windows: `set PYTHONPATH=.` (cmd) or `$env:PYTHONPATH="."` (PowerShell) if you need to run Alembic from another location.

**Reset the local database:**

```sql
DROP SCHEMA public CASCADE; CREATE SCHEMA public;
```

Then run `alembic upgrade head` again.

---

## Full environment variables

| Variable | Default | Required? | Usage |
|---|---|---|---|
| `SECRET_KEY` | — | Yes | JWT signing |
| `ALGORITHM` | `HS256` | No | Token algorithm |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `30` | No | Access token lifetime |
| `REFRESH_TOKEN_EXPIRE_DAYS` | `7` | No | Refresh token lifetime |
| `DATABASE_URL` | — | Yes | PostgreSQL connection |
| `TEST_DATABASE_URL` | — | No | Isolated database for tests |
| `CORS_ORIGINS` | `http://localhost:8800,https://moisesmayyer.github.io` | No | Allowed origins (comma-separated) |

> [!WARNING]
> `.env` holds secrets and is ignored by Git. Never commit the `SECRET_KEY`, the database password, or a real `.env`.

---

## Tests

The suite uses a **real PostgreSQL** and recreates the schema on every test. Create the database once:

```bash
createdb -h localhost -U postgres test_controle_financeiro
pip install -r requirements.txt
pytest tests/test_routers
```

`tests/conftest.py` derives `test_controle_financeiro` from `DATABASE_URL`, accepts `TEST_DATABASE_URL`, and only runs if the database name starts with `test_`.

---

## Full API examples (curl)

### Basic flow

```bash
# 1. Create account
curl -X POST http://localhost:8000/usuarios/ \
  -H "Content-Type: application/json" \
  -d '{"nome": "Ana", "email": "ana@email.com", "senha": "senha123"}'

# 2. Login (form-urlencoded, OAuth2 standard)
curl -X POST http://localhost:8000/auth/login \
  -d "username=ana@email.com&password=senha123"

# 3. Save the access token and create a transaction
TOKEN="paste-the-access-token-here"
curl -X POST http://localhost:8000/transacoes/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"descricao": "Salário", "valor": 3000, "tipo": "receita", "data": "2026-10-01"}'
```

### Refresh, category with limit, goal and reports

```bash
# Renew the token pair (stateless rotation: the old refresh token expires naturally)
curl -X POST http://localhost:8000/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{"refresh_token": "paste-the-refresh-token"}'

# Category with a R$ 400 limit and R$ 100 initial balance
curl -X POST http://localhost:8000/categorias/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"nome": "Lazer", "valor_inicial": 100, "valor_limite": 400}'

# Goal with a contribution
curl -X POST http://localhost:8000/metas/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"nome": "Viagem", "valor_inicial": 250, "valor_final": 1000, "data_inicio": "2026-10-01", "data_fim": "2026-12-31"}'

curl -X POST http://localhost:8000/metas/1/adicionar-valor \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"valor": 750}'

# Monthly expense report
curl "http://localhost:8000/relatorios/valor_despesas?ano=2026&mes=10" \
  -H "Authorization: Bearer $TOKEN"
```

### Local frontend

ES modules require HTTP (`file://` does not work):

```bash
python -m http.server 8800 --directory frontend
```

Open **http://localhost:8800**.

> [!NOTE]
> With Docker Compose, the API CORS allows `http://localhost:5500`. If you serve the frontend on another port, adjust `CORS_ORIGINS` in `docker-compose.yaml`.

---

## Project structure

```text
.
├── alembic.ini                  # Alembic configuration
├── migrations/                  # Database migrations
│   ├── env.py
│   └── versions/                # Revisions
├── src/
│   ├── main.py                  # App and routers
│   ├── dados/
│   │   ├── config.py            # Settings from .env
│   │   ├── database.py          # Engine, Base and SessionLocal
│   │   ├── dependencies.py      # get_db and verificar_token
│   │   ├── security.py          # Argon2 and JWT
│   │   ├── limiter.py           # Rate limiting
│   │   ├── models/              # SQLAlchemy tables
│   │   │   ├── __init__.py
│   │   │   ├── mixins.py        # TimestampMixin
│   │   │   ├── usuario.py
│   │   │   ├── transacao.py
│   │   │   ├── categoria.py
│   │   │   └── meta.py
│   │   └── schemas/             # Pydantic schemas
│   │       ├── usuario.py
│   │       ├── token.py
│   │       ├── transacao.py
│   │       ├── categoria.py
│   │       ├── meta.py
│   │       └── relatorio.py
│   └── rotas/
│       ├── auth/crud.py         # Login, refresh, /me
│       ├── usuarios/crud.py
│       ├── transacoes/crud.py
│       ├── categorias/crud.py   # Aggregates
│       ├── metas/crud.py        # Contributions
│       └── relatorios/crud.py
├── tests/
│   ├── conftest.py              # Fixtures and test database
│   └── test_routers/            # 249 tests: auth, users, categories, transactions, goals, reports
├── frontend/                    # Frontend (HTML/CSS/JS)
├── docs/                        # Project documentation
├── pyproject.toml
├── requirements.txt
└── .env.example                 # Environment variables example (create manually)
```

### Migration history

The schema is versioned by Alembic; the initial revision (`ca0004d3e874`) creates the four tables, indexes and constraints. Revision `aff658fec782` adds audit timestamps. Apply with `alembic upgrade head`.

---

## Technical decisions (ADR)

| Topic | Decision | Rationale |
|---|---|---|
| Password hashing | `pwdlib`/Argon2 instead of `passlib` | `passlib` depends on `crypt`, removed in Python 3.13; `pwdlib` keeps Argon2 without that dependency |
| Pydantic validators | On `*Create` schemas, not on `*Base` | `*Response` schemas inherit from `*Base`; validating there would run after `commit` — a goal at 100% returned `500` with the data already saved |
| Serialization | `response_model` on routes | Without it, FastAPI serializes the whole SQLAlchemy object; one response leaked `senha_hash` |
| Isolation | `usuario_id` in the query, with `404` | Avoids confirming another account's data; `/usuarios` uses `403` |
| Migrations | Alembic instead of `create_all` | Schema is versioned by migrations; the application does not create tables on startup |
| Money type | `float` instead of `Decimal` | Personal finance, not accounting; in production, `Decimal` or cents would avoid rounding issues |
| Refresh token | Stateless rotation | On each `/auth/refresh` call, new tokens are issued; the old refresh token expires by time (`exp`). No server-side storage or revocation |
| Auditing | `TimestampMixin` | `criado_em` and `atualizado_em` with `server_default=func.now()` and `onupdate=func.now()` on all tables |

---

## Frontend note

> [!NOTE]
> The frontend was built with AI assistance. Since the project's focus is the **backend**, the interface serves only as a visual demo to test the API.

---

## Deploy (details)

### API (Render)

- **Root directory:** repository root.
- **Build:** `pip install -r requirements.txt`
- **Start:** `alembic upgrade head && cd src && uvicorn main:app --host 0.0.0.0 --port $PORT`
- **Variables:** same as `.env` (including Neon's `DATABASE_URL`).

> [!IMPORTANT]
> Render's free tier sleeps the API. The first request after a period of inactivity may take a few seconds (**cold start**).

### Database (Neon)

- Managed PostgreSQL, `main` branch for production.
- `DATABASE_URL` format: `postgresql+psycopg://user:pass@ep-xxx.region.aws.neon.tech/dbname?sslmode=require`.
- Migrations applied on Render start via `alembic upgrade head`.

### CORS

In production, keep only the published origin:

```env
CORS_ORIGINS=https://seu-frontend.github.io
```

For local development, add `http://localhost:8800` and `http://127.0.0.1:8800`.
