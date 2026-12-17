<h1 align="center">Controle Financeiro API</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python&logoColor=white" alt="Python">
  <img src="https://img.shields.io/badge/FastAPI-0.162-009688?logo=fastapi&logoColor=white" alt="FastAPI">
  <img src="https://img.shields.io/badge/SQLAlchemy-2.1-D71F00" alt="SQLAlchemy">
  <img src="https://img.shields.io/badge/Pydantic-2.14-E92063" alt="Pydantic">
  <img src="https://img.shields.io/badge/PostgreSQL-18-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL">
  <img src="https://img.shields.io/badge/Alembic-1.20-6BA81E" alt="Alembic">
  <img src="https://img.shields.io/badge/pytest-249%20testes-0A9EDC?logo=pytest&logoColor=white" alt="pytest">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Render-46E3B7?logo=render&logoColor=white" alt="Render">
  <img src="https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white" alt="Docker">
</p>

<p align="center">Idioma: <strong>Português (BR)</strong> · <a href="../README.md">English</a></p>

<p align="center">API REST <strong>multi-usuário</strong> de controle financeiro pessoal com autenticação JWT, isolamento de dados por usuário e deploy no Render + Neon.</p>

---

[API](https://controle-financeiro-api.onrender.com) · [Swagger](https://controle-financeiro-api.onrender.com/docs)

## Sumário

[Sobre](#sobre-o-projeto) · [Funcionalidades](#funcionalidades) · [Como rodar](#como-rodar) · [Deploy](#deploy) · [Como usar](#como-usar) · [Endpoints](#endpoints) · [Regras](#regras-de-negócio) · [Modelo de dados](#modelo-de-dados) · [Detalhes técnicos](#detalhes-técnicos) · [Status](#status-do-projeto)

## Sobre o projeto

O sistema registra transações (receitas e despesas), organiza-as em categorias com limite de gastos e acompanha metas com percentual de progresso.

O diferencial é o **multi-usuário**: cada conta vê apenas os próprios dados, filtrados pelo `usuario_id` do token — nunca pelo corpo da requisição. Um **admin** lista usuários e gerencia qualquer conta.

**O que o projeto cobre hoje:** autenticação, gestão de conta, CRUD de transações, categorias, metas e relatórios mensais. Ficam de fora recursos como importação/exportação, gráficos, recorrência e painel de administração.

## Funcionalidades

- **Contas:** cadastro, login, perfil, troca de senha, desativação e exclusão (remove dados em cascata).
- **Login:** senha protegida com **Argon2**, access token JWT de 30 min e refresh token de 7 dias com rotação stateless (novos tokens emitidos a cada refresh; tokens antigos expiram naturalmente).
- **Transações:** criar, listar, buscar, atualizar, excluir, com paginação, busca por descrição e filtros por tipo, categoria e período.
- **Categorias:** CRUD com agregados automáticos (saldo, total receitas/despesas, % do limite) e validação de limite > inicial.
- **Metas:** CRUD com aporte progressivo, teto de 100% no progresso e validação de datas/valores.
- **Relatórios:** soma mensal de receitas e despesas com isolamento por usuário.
- **Isolamento:** toda consulta usa o `usuario_id` do token; acesso a dado alheio responde **404**.
- **Auditoria:** timestamps `criado_em` e `atualizado_em` em todas as tabelas.
- **Produção:** migrações com Alembic, CORS restrito, rate limiting e health check.

## Como rodar

### Com Docker Compose

Requisitos: Git, Docker e o plugin Docker Compose. O frontend fornecido está configurado para a API publicada; o Compose inicia somente a API e o banco.

```bash
git clone https://github.com/MoisesMayyer/Sistema-de-Controle-Financeiro
cd controle_financeiro
docker compose up --build
```

O Compose inicia o PostgreSQL e a API, aguarda o banco ficar saudável e aplica as migrações antes de iniciar a aplicação. A API fica disponível em **http://localhost:8000** e a documentação em **http://localhost:8000/docs**.

Para parar os serviços, use `Ctrl+C` e depois `docker compose down`. Os dados do PostgreSQL permanecem no volume `dados_postgres`; para removê-los também, use `docker compose down -v`.

O Compose permite CORS para `http://localhost:5500`. Se servir outro frontend local, ajuste `CORS_ORIGINS` no `docker-compose.yaml` para a origem usada.

> [!IMPORTANT]
> As credenciais definidas no `docker-compose.yaml` são apenas para desenvolvimento local. Não as reutilize em produção.

### Variáveis de ambiente (resumo)

| Variável | Padrão | Uso |
|---|---|---|
| `SECRET_KEY` | — | Assinatura do JWT (obrigatória) |
| `ALGORITHM` | `HS256` | Algoritmo do token |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | `30` | Validade do access token |
| `REFRESH_TOKEN_EXPIRE_DAYS` | `7` | Validade do refresh token |
| `DATABASE_URL` | — | Conexão PostgreSQL (obrigatória) |
| `TEST_DATABASE_URL` | — | Banco isolado para testes (opcional) |
| `CORS_ORIGINS` | `http://localhost:8800,https://moisesmayyer.github.io` | Origens permitidas, separadas por vírgula |

> [!WARNING]
> `.env` contém segredos e é ignorado pelo Git. Nunca faça commit da `SECRET_KEY`, da senha do banco ou de um `.env` real.

[Comandos Alembic, reset do banco, testes e tabela completa de variáveis → `detalhes.md`](detalhes.md#comandos-alembic-migrações)

## Deploy

**API — Render**

- **Root directory:** raiz do repositório.
- **Build:** `pip install -r requirements.txt`
- **Start:** `alembic upgrade head && cd src && uvicorn main:app --host 0.0.0.0 --port $PORT`
- **Variáveis:** as mesmas do `.env` (incluindo `DATABASE_URL` do Neon).

**Banco — Neon**

- PostgreSQL gerenciado, branch `main` para produção.
- Migrações aplicadas no start do Render via `alembic upgrade head`.

**CORS**

Em produção, mantenha apenas a origem publicada (`CORS_ORIGINS=https://seu-frontend.github.io`).

> [!IMPORTANT]
> O plano gratuito do Render coloca a API para dormir. A primeira requisição depois de um tempo parada pode levar alguns segundos (**cold start**).

[Detalhes de deploy (formato da URL do Neon, CORS local) → `detalhes.md`](detalhes.md#deploy-detalhes)

## Como usar

Se o frontend estiver aberto, crie uma conta pela tela de cadastro — ele já entra em seguida. Para testar a API direto:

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

[Exemplos completos (refresh, categoria com limite, meta e relatórios) → `detalhes.md`](detalhes.md#exemplos-completos-da-api-curl)

Frontend local (módulos ES precisam de HTTP; `file://` não funciona):

```bash
python -m http.server 8800 --directory frontend
```

Abra **http://localhost:8800**.

## Endpoints

| Método | Rota | Descrição |
|---|---|---|
| `GET` | `/` | Informações da API |
| `GET` | `/health` | Health check |
| `POST` | `/usuarios/` | Criar conta |
| `GET` | `/usuarios/` | Listar usuários (admin lista todos; comum, só a si) |
| `GET` | `/usuarios/{id}` | Buscar usuário (admin ou o próprio) |
| `PUT` | `/usuarios/{id}` | Atualizar usuário |
| `PATCH` | `/usuarios/{id}/cancelar` | Desativar conta |
| `DELETE` | `/usuarios/{id}` | Excluir conta (cascata) |
| `POST` | `/auth/login` | Login (retorna access + refresh) |
| `POST` | `/auth/refresh` | Rotacionar refresh token |
| `GET` | `/auth/me` | Perfil do usuário autenticado |
| `POST` | `/transacoes/` | Criar transação |
| `GET` | `/transacoes/` | Listar (paginado, com filtros) |
| `GET` | `/transacoes/{id}` | Buscar por ID |
| `PUT` | `/transacoes/{id}` | Atualizar transação |
| `DELETE` | `/transacoes/{id}` | Excluir transação |
| `POST` | `/categorias/` | Criar categoria |
| `GET` | `/categorias/` | Listar categorias (com agregados) |
| `GET` | `/categorias/{id}` | Buscar por ID |
| `PUT` | `/categorias/{id}` | Atualizar categoria |
| `DELETE` | `/categorias/{id}` | Excluir categoria |
| `POST` | `/metas/` | Criar meta |
| `GET` | `/metas/` | Listar metas |
| `GET` | `/metas/{id}` | Buscar por ID |
| `PUT` | `/metas/{id}` | Atualizar meta |
| `DELETE` | `/metas/{id}` | Excluir meta |
| `POST` | `/metas/{id}/adicionar-valor` | Adicionar aporte à meta |
| `GET` | `/relatorios/receitas` | Receitas do período |
| `GET` | `/relatorios/despesas` | Despesas do período |
| `GET` | `/relatorios/valor_receita` | Soma mensal de receitas |
| `GET` | `/relatorios/valor_despesas` | Soma mensal de despesas |

## Regras de negócio

| Recurso | Regra |
|---|---|
| Usuário | Nome 3–100 caracteres; e-mail válido e único; senha 6+ caracteres. Só admin altera `ativo`; `admin` não é editável pela API |
| Transação | `valor > 0`; `tipo` receita/despesa; `data` obrigatória; `descricao` 1–255 caracteres. Categoria deve existir e pertencer ao usuário |
| Categoria | Nome único por usuário; `valor_limite > valor_inicial > 0`; não removível com transações; `saldo = inicial + receitas − despesas`; teto de 100% no `% limite` |
| Meta | `valor_inicial >= 0`; `valor_final >= valor_inicial > 0`; `data_fim > data_inicio` quando ambas definidas; aporte positivo limitado ao `valor_final`; teto de 100% no `%` |

> [!CAUTION]
> A exclusão da conta é definitiva e remove todas as transações, categorias, metas e sessões. A API não oferece recuperação nem lixeira.

## Modelo de dados

```text
usuarios (1) ──< categorias
               ──< transacoes
               ──< metas
categorias (1) ──< transacoes
```

| Tabela | Campos principais |
|---|---|
| `usuarios` | `id`, `nome`, `email` (único), `senha_hash`, `ativo`, `admin`, `criado_em`, `atualizado_em` |
| `categorias` | `id`, `nome`, `valor_inicial`, `valor_limite`, `usuario_id`, `criado_em`, `atualizado_em` |
| `transacoes` | `id`, `descricao`, `valor`, `tipo`, `data`, `categoria_id` (opcional), `usuario_id`, `criado_em`, `atualizado_em` |
| `metas` | `id`, `nome`, `valor_inicial`, `valor_final`, `data_inicio`, `data_fim`, `usuario_id`, `criado_em`, `atualizado_em` |

- `usuarios.email` é único e indexado; `categorias` tem `UNIQUE (usuario_id, nome)`.
- `usuario_id` é `NOT NULL` e indexado em `categorias`, `transacoes` e `metas`; remover um usuário apaga seus dados em cascata pelo ORM.
- `transacoes.categoria_id` é opcional e referencia `categorias.id`; transações sem categoria não entram nos agregados.

## Detalhes técnicos

Comandos Alembic, tabela completa de variáveis de ambiente, testes, exemplos completos de curl, estrutura de pastas, decisões técnicas (ADR), nota do frontend e detalhes de deploy:

→ **[`detalhes.md`](detalhes.md)**

## Status do projeto

O projeto está no ar: API no Render, banco no Neon e CRUD completo com JWT sobre PostgreSQL. Autenticação, isolamento por usuário, paginação, filtros, agregados de categorias, metas com progresso e relatórios mensais funcionando. A suíte tem 249 testes, mypy limpo e cobertura alta. Próximos passos: CI no GitHub Actions e versão do `.env.example`.
