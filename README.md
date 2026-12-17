<h1 align="center">FinanceManagerAPI</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python&logoColor=white" alt="Python">
  <img src="https://img.shields.io/badge/FastAPI-0.162-009688?logo=fastapi&logoColor=white" alt="FastAPI">
  <img src="https://img.shields.io/badge/SQLAlchemy-2.1-D71F00" alt="SQLAlchemy">
  <img src="https://img.shields.io/badge/Pydantic-2.14-E92063" alt="Pydantic">
  <img src="https://img.shields.io/badge/PostgreSQL-18-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL">
  <img src="https://img.shields.io/badge/Alembic-1.20-6BA81E" alt="Alembic">
  <img src="https://img.shields.io/badge/pytest-249%20tests-0A9EDC?logo=pytest&logoColor=white" alt="pytest">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Render-46E3B7?logo=render&logoColor=white" alt="Render">
  <img src="https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white" alt="Docker">
</p>

<p align="center">Language: <strong>English</strong> · <a href="docs/README.pt-BR.md">Português (BR)</a></p>

<p align="center"><strong>Multi-user</strong> personal finance REST API with JWT authentication, per-user data isolation, deployed on Render + Neon.</p>

---

[API](https://controle-financeiro-api.onrender.com) · [Swagger](https://controle-financeiro-api.onrender.com/docs)

## Table of Contents

[Overview](#overview) · [Features](#features) · [Running locally](#running-locally) · [Deploy](#deploy) · [Usage](#usage) · [Endpoints](#endpoints) · [Business rules](#business-rules) · [Data model](#data-model) · [Technical details](#technical-details) · [Status](#project-status)

## Overview

The system records transactions (income and expenses), organizes them into categories with spending limits, and tracks goals with progress percentages.

Its differentiator is **multi-user**: each account only sees its own data, filtered by the `usuario_id` from the token — never from the request body. An **admin** can list users and manage any account.

**What the project covers today:** authentication, account management, transaction CRUD, categories, goals and monthly reports. Out of scope: import/export, charts, recurrence and an admin panel.

## Features

- **Accounts:** sign-up, login, profile, password change, deactivation and deletion (removes data in cascade).
- **Login:** password protected with **Argon2**, 30-min JWT access token and 7-day refresh token with stateless rotation (new tokens issued on every refresh; old tokens expire naturally).
- **Transactions:** create, list, search, update, delete, with pagination, description search and filters by type, category and period.
- **Categories:** CRUD with automatic aggregates (balance, total income/expenses, % of limit) and limit > initial validation.
- **Goals:** CRUD with progressive contributions, 100% cap on progress and date/value validation.
- **Reports:** monthly sum of income and expenses with per-user isolation.
- **Isolation:** every query uses the `usuario_id` from the token; accessing another user's data returns **404**.
- **Auditing:** `criado_em` and `atualizado_em` timestamps on all tables.
- **Production:** Alembic migrations, restricted CORS, rate limiting and health check.

## Running locally

### With Docker Compose

Prerequisites: Git, Docker and the Docker Compose plugin. The provided frontend is configured for the published API; Compose starts only the API and the database.

```bash
git clone https://github.com/MoisesMayyer/Sistema-de-Controle-Financeiro
cd controle_financeiro
docker compose up --build
```

Compose starts PostgreSQL and the API, waits for the database to be healthy and applies migrations before starting the application. The API is available at **http://localhost:8000** and the docs at **http://localhost:8000/docs**.

To stop the services, press `Ctrl+C` and then `docker compose down`. PostgreSQL data remains in the `dados_postgres` volume; to remove it too, use `docker compose down -v`.

Compose allows CORS for `http://localhost:5500`. If you serve another local frontend, adjust `CORS_ORIGINS` in `docker-compose.yaml` to the origin you use.

> [!IMPORTANT]
> The credentials defined in `docker-compose.yaml` are for local development only. Do not reuse them in production.

### Environment variables (summary)

| Variable | Default | Usage |
|---|---|---|
| `SECRET_KEY` | — | JWT signing (required) |
| `ALGORITHM` | `HS256` | Token algorithm |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `30` | Access token lifetime |
| `REFRESH_TOKEN_EXPIRE_DAYS` | `7` | Refresh token lifetime |
| `DATABASE_URL` | — | PostgreSQL connection (required) |
| `TEST_DATABASE_URL` | — | Isolated database for tests (optional) |
| `CORS_ORIGINS` | `http://localhost:8800,https://moisesmayyer.github.io` | Allowed origins (comma-separated) |

> [!WARNING]
> `.env` holds secrets and is ignored by Git. Never commit the `SECRET_KEY`, the database password, or a real `.env`.

[Alembic commands, database reset, tests and full variable table → `docs/details.md`](docs/details.md#alembic-commands-migrations)

## Deploy

**API — Render**

- **Root directory:** repository root.
- **Build:** `pip install -r requirements.txt`
- **Start:** `alembic upgrade head && cd src && uvicorn main:app --host 0.0.0.0 --port $PORT`
- **Variables:** same as `.env` (including Neon's `DATABASE_URL`).

**Database — Neon**

- Managed PostgreSQL, `main` branch for production.
- Migrations applied on Render start via `alembic upgrade head`.

**CORS**

In production, keep only the published origin (`CORS_ORIGINS=https://seu-frontend.github.io`).

> [!IMPORTANT]
> Render's free tier sleeps the API. The first request after a period of inactivity may take a few seconds (**cold start**).

[Deploy details (Neon URL format, local CORS) → `docs/details.md`](docs/details.md#deploy-details)

## Usage

If the frontend is open, create an account on the sign-up screen — it signs you in automatically. To test the API directly:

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

[Full examples (refresh, category with limit, goal and reports) → `docs/details.md`](docs/details.md#full-api-examples-curl)

Local frontend (ES modules require HTTP; `file://` does not work):

```bash
python -m http.server 8800 --directory frontend
```

Open **http://localhost:8800**.

## Endpoints

| Method | Route | Description |
|---|---|---|
| `GET` | `/` | API information |
| `GET` | `/health` | Health check |
| `POST` | `/usuarios/` | Create account |
| `GET` | `/usuarios/` | List users (admin lists all; regular users, only themselves) |
| `GET` | `/usuarios/{id}` | Get user (admin or self) |
| `PUT` | `/usuarios/{id}` | Update user |
| `PATCH` | `/usuarios/{id}/cancelar` | Deactivate account |
| `DELETE` | `/usuarios/{id}` | Delete account (cascade) |
| `POST` | `/auth/login` | Login (returns access + refresh) |
| `POST` | `/auth/refresh` | Rotate refresh token |
| `GET` | `/auth/me` | Authenticated user profile |
| `POST` | `/transacoes/` | Create transaction |
| `GET` | `/transacoes/` | List (paginated, with filters) |
| `GET` | `/transacoes/{id}` | Get by ID |
| `PUT` | `/transacoes/{id}` | Update transaction |
| `DELETE` | `/transacoes/{id}` | Delete transaction |
| `POST` | `/categorias/` | Create category |
| `GET` | `/categorias/` | List categories (with aggregates) |
| `GET` | `/categorias/{id}` | Get by ID |
| `PUT` | `/categorias/{id}` | Update category |
| `DELETE` | `/categorias/{id}` | Delete category |
| `POST` | `/metas/` | Create goal |
| `GET` | `/metas/` | List goals |
| `GET` | `/metas/{id}` | Get by ID |
| `PUT` | `/metas/{id}` | Update goal |
| `DELETE` | `/metas/{id}` | Delete goal |
| `POST` | `/metas/{id}/adicionar-valor` | Add contribution to goal |
| `GET` | `/relatorios/receitas` | Income for the period |
| `GET` | `/relatorios/despesas` | Expenses for the period |
| `GET` | `/relatorios/valor_receita` | Monthly income sum |
| `GET` | `/relatorios/valor_despesas` | Monthly expense sum |

## Business rules

| Resource | Rule |
|---|---|
| User | Name 3–100 characters; valid, unique email; password 6+ characters. Only admin changes `ativo`; `admin` is not editable through the API |
| Transaction | `valor > 0`; `tipo` income/expense; `data` required; `descricao` 1–255 characters. Category must exist and belong to the user |
| Category | Unique name per user; `valor_limite > valor_inicial > 0`; cannot be deleted while it has transactions; `saldo = inicial + receitas − despesas`; 100% cap on `% limite` |
| Goal | `valor_inicial >= 0`; `valor_final >= valor_inicial > 0`; `data_fim > data_inicio` when both are set; positive contribution capped at `valor_final`; 100% cap on `%` |

> [!CAUTION]
> Account deletion is permanent and removes all transactions, categories, goals and sessions. The API offers no recovery or trash bin.

## Data model

```text
usuarios (1) ──< categorias
               ──< transacoes
               ──< metas
categorias (1) ──< transacoes
```

| Table | Main fields |
|---|---|
| `usuarios` | `id`, `nome`, `email` (unique), `senha_hash`, `ativo`, `admin`, `criado_em`, `atualizado_em` |
| `categorias` | `id`, `nome`, `valor_inicial`, `valor_limite`, `usuario_id`, `criado_em`, `atualizado_em` |
| `transacoes` | `id`, `descricao`, `valor`, `tipo`, `data`, `categoria_id` (optional), `usuario_id`, `criado_em`, `atualizado_em` |
| `metas` | `id`, `nome`, `valor_inicial`, `valor_final`, `data_inicio`, `data_fim`, `usuario_id`, `criado_em`, `atualizado_em` |

- `usuarios.email` is unique and indexed; `categorias` has `UNIQUE (usuario_id, nome)`.
- `usuario_id` is `NOT NULL` and indexed on `categorias`, `transacoes` and `metas`; deleting a user removes their data in cascade via the ORM.
- `transacoes.categoria_id` is optional and references `categorias.id`; transactions without a category are not included in aggregates.

## Technical details

Alembic commands, full environment variable table, tests, complete curl examples, folder structure, technical decisions (ADR), frontend note and deploy details:

→ **[`docs/details.md`](docs/details.md)**

## Project status

The project is live: API on Render, database on Neon and full CRUD with JWT over PostgreSQL. Authentication, per-user isolation, pagination, filters, category aggregates, goals with progress and monthly reports are working. The suite has 249 tests, mypy is clean and coverage is high. Next steps: GitHub Actions CI and a versioned `.env.example`.