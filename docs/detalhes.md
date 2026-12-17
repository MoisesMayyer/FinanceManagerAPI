<h1 align="center">Detalhes Técnicos — Controle Financeiro API</h1>

<p align="center">Idioma: <strong>Português (BR)</strong> · <a href="details.md">English</a></p>

---

Documento com aprofundamento técnico do projeto. Para visão geral, como rodar, rotas e regras de negócio, consulte o [`README.pt-BR.md`](README.pt-BR.md).

## Sumário

[Comandos Alembic](#comandos-alembic-migrações) · [Variáveis de ambiente](#variáveis-de-ambiente-completas) · [Testes](#testes) · [Exemplos completos da API](#exemplos-completos-da-api-curl) · [Estrutura do projeto](#estrutura-do-projeto) · [Decisões técnicas](#decisões-técnicas-adr) · [Nota sobre o frontend](#nota-sobre-o-frontend) · [Deploy](#deploy-detalhes)

---

## Comandos Alembic (migrações)

| Comando | Descrição |
|---|---|
| `alembic upgrade head` | Aplica as migrações pendentes |
| `alembic current` | Mostra a revisão aplicada |
| `alembic history` | Lista o histórico |
| `alembic revision --autogenerate -m "descricao"` | Cria uma nova revisão a partir dos models |
| `alembic downgrade -1` | Desfaz a última migração |

> [!TIP]
> O schema vem das migrações, não de `create_all`. Na execução local, rode `alembic upgrade head` da raiz (onde está o `alembic.ini`). O Uvicorn roda de dentro de `src/`. No Docker Compose, as migrações são aplicadas automaticamente ao iniciar a API.
>
> No Windows: `set PYTHONPATH=.` (cmd) ou `$env:PYTHONPATH="."` (PowerShell) se precisar rodar o Alembic de outro local.

**Zerar o banco local:**

```sql
DROP SCHEMA public CASCADE; CREATE SCHEMA public;
```

Depois rode `alembic upgrade head` novamente.

---

## Variáveis de ambiente (completas)

| Variável | Padrão | Obrigatória? | Uso |
|---|---|---|---|
| `SECRET_KEY` | — | Sim | Assinatura do JWT |
| `ALGORITHM` | `HS256` | Não | Algoritmo do token |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `30` | Não | Validade do access token |
| `REFRESH_TOKEN_EXPIRE_DAYS` | `7` | Não | Validade do refresh token |
| `DATABASE_URL` | — | Sim | Conexão PostgreSQL |
| `TEST_DATABASE_URL` | — | Não | Banco isolado para testes |
| `CORS_ORIGINS` | `http://localhost:8800,https://moisesmayyer.github.io` | Não | Origens permitidas, separadas por vírgula |

> [!WARNING]
> `.env` contém segredos e é ignorado pelo Git. Nunca faça commit da `SECRET_KEY`, da senha do banco ou de um `.env` real.

---

## Testes

A suíte usa **PostgreSQL real** e recria o schema a cada teste. Crie o banco uma vez:

```bash
createdb -h localhost -U postgres test_controle_financeiro
pip install -r requirements.txt
pytest tests/test_routers
```

O `tests/conftest.py` deriva `test_controle_financeiro` a partir de `DATABASE_URL`, aceita `TEST_DATABASE_URL` e só roda se o nome do banco começar com `test_`.

---

## Exemplos completos da API (curl)

### Fluxo básico

```bash
# 1. Criar conta
curl -X POST http://localhost:8000/usuarios/ \
  -H "Content-Type: application/json" \
  -d '{"nome": "Ana", "email": "ana@email.com", "senha": "senha123"}'

# 2. Login (form-urlencoded, padrão OAuth2)
curl -X POST http://localhost:8000/auth/login \
  -d "username=ana@email.com&password=senha123"

# 3. Guardar o access token e criar uma transação
TOKEN="cole-o-access-token-aqui"
curl -X POST http://localhost:8000/transacoes/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"descricao": "Salário", "valor": 3000, "tipo": "receita", "data": "2026-10-01"}'
```

### Refresh, categoria com limite, meta e relatórios

```bash
# Renova o par de tokens (rotação stateless: o refresh antigo expira naturalmente)
curl -X POST http://localhost:8000/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{"refresh_token": "cole-o-refresh-token"}'

# Categoria com limite de R$ 400 e saldo inicial de R$ 100
curl -X POST http://localhost:8000/categorias/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"nome": "Lazer", "valor_inicial": 100, "valor_limite": 400}'

# Meta com aporte
curl -X POST http://localhost:8000/metas/ \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"nome": "Viagem", "valor_inicial": 250, "valor_final": 1000, "data_inicio": "2026-10-01", "data_fim": "2026-12-31"}'

curl -X POST http://localhost:8000/metas/1/adicionar-valor \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"valor": 750}'

# Relatório mensal de despesas
curl "http://localhost:8000/relatorios/valor_despesas?ano=2026&mes=10" \
  -H "Authorization: Bearer $TOKEN"
```

### Frontend local

Módulos ES precisam de HTTP (`file://` não funciona):

```bash
python -m http.server 8800 --directory frontend
```

Abra **http://localhost:8800**.

> [!NOTE]
> Com o Docker Compose, o CORS da API permite `http://localhost:5500`. Se servir o frontend em outra porta, ajuste `CORS_ORIGINS` no `docker-compose.yaml`.

---

## Estrutura do projeto

```text
.
├── alembic.ini                  # Configuração do Alembic
├── migrations/                  # Migrações do banco
│   ├── env.py
│   └── versions/                # Revisões
├── src/
│   ├── main.py                  # App e routers
│   ├── dados/
│   │   ├── config.py            # Settings do .env
│   │   ├── database.py          # Engine, Base e SessionLocal
│   │   ├── dependencies.py      # get_db e verificar_token
│   │   ├── security.py          # Argon2 e JWT
│   │   ├── limiter.py           # Rate limiting
│   │   ├── models/              # Tabelas SQLAlchemy
│   │   │   ├── __init__.py
│   │   │   ├── mixins.py        # TimestampMixin
│   │   │   ├── usuario.py
│   │   │   ├── transacao.py
│   │   │   ├── categoria.py
│   │   │   └── meta.py
│   │   └── schemas/             # Schemas Pydantic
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
│       ├── categorias/crud.py   # Agregados
│       ├── metas/crud.py        # Aporte
│       └── relatorios/crud.py
├── tests/
│   ├── conftest.py              # Fixtures e banco de teste
│   └── test_routers/            # 249 testes: auth, usuários, categorias, transações, metas, relatórios
├── frontend/                    # Frontend (HTML/CSS/JS)
├── docs/                        # Documentação do projeto
├── pyproject.toml
├── requirements.txt
└── .env.example                 # Exemplo de variáveis de ambiente (criar manualmente)
```

### Histórico de migrações

O schema é versionado pelo Alembic; a revisão inicial (`ca0004d3e874`) cria as quatro tabelas, os índices e as constraints. A revisão `aff658fec782` adiciona timestamps de auditoria. Aplique com `alembic upgrade head`.

---

## Decisões técnicas (ADR)

| Tema | Decisão | Motivo |
|---|---|---|
| Hash de senha | `pwdlib`/Argon2 em vez de `passlib` | `passlib` depende do `crypt`, removido no Python 3.13; `pwdlib` mantém o Argon2 sem essa dependência |
| Validadores Pydantic | Nos schemas `*Create`, não no `*Base` | Os `*Response` herdam de `*Base`; validar ali rodaria após o `commit` — uma meta em 100% retornava `500` com o dado salvo |
| Serialização | `response_model` nas rotas de retorno | Sem ele, o FastAPI serializa o objeto SQLAlchemy inteiro; uma resposta chegou a expor `senha_hash` |
| Isolamento | `usuario_id` na query, com `404` | Evita confirmar dados de outra conta; `/usuarios` usa `403` |
| Migrações | Alembic em vez de `create_all` | O schema é versionado por migrações; a aplicação não cria tabelas na inicialização |
| Tipo monetário | `float` em vez de `Decimal` | Controle pessoal, não contabilidade; em produção, `Decimal` ou centavos evitariam arredondamentos |
| Refresh token | Rotativo stateless | A cada uso do `/auth/refresh`, novos tokens são emitidos; o refresh antigo expira pelo tempo (`exp`). Não há armazenamento nem revogação no servidor |
| Auditoria | `TimestampMixin` | `criado_em` e `atualizado_em` com `server_default=func.now()` e `onupdate=func.now()` em todas as tabelas |

---

## Nota sobre o frontend

> [!NOTE]
> O frontend foi feito com ajuda de inteligência artificial. Como o foco do projeto é o **backend**, a interface serve apenas como demonstração visual para testar a API.

---

## Deploy (detalhes)

### API (Render)

- **Root directory:** raiz do repositório.
- **Build:** `pip install -r requirements.txt`
- **Start:** `alembic upgrade head && cd src && uvicorn main:app --host 0.0.0.0 --port $PORT`
- **Variáveis:** as mesmas do `.env` (incluindo `DATABASE_URL` do Neon).

> [!IMPORTANT]
> O plano gratuito do Render coloca a API para dormir. A primeira requisição depois de um tempo parada pode levar alguns segundos (**cold start**).

### Banco (Neon)

- PostgreSQL gerenciado, branch `main` para produção.
- `DATABASE_URL` no formato `postgresql+psycopg://user:pass@ep-xxx.region.aws.neon.tech/dbname?sslmode=require`.
- Migrações aplicadas no start do Render via `alembic upgrade head`.

### CORS

Em produção, mantenha apenas a origem publicada:

```env
CORS_ORIGINS=https://seu-frontend.github.io
```

Para desenvolver localmente, adicione `http://localhost:8800` e `http://127.0.0.1:8800`.
