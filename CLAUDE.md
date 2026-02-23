# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

### Development

```bash
bin/dev          # Start all dev processes (Rails server + JS/CSS watchers via Foreman)
bin/setup        # Install dependencies, prepare DB, start dev server
```

### Testing

```bash
bin/rails test                    # Run all unit/integration tests
bin/rails test test/models/foo_test.rb  # Run a single test file
bin/rails test test/models/foo_test.rb:42  # Run a single test at line
bin/rails test:system             # Run system tests (Capybara + Selenium)
bin/rails db:test:prepare         # Prepare test database
```

### Linting & Security

```bash
bin/rubocop                       # Lint Ruby code (Omakase style)
bin/rubocop -a                    # Auto-fix offenses
bin/brakeman                      # Static security analysis
bin/bundler-audit                 # Check gems for vulnerabilities
yarn audit                        # Check JS dependencies
```

### Full CI Pipeline

```bash
bin/ci                            # Run complete CI: setup → lint → security → tests
```

### Database

```bash
bin/rails db:create               # Create databases
bin/rails db:migrate              # Run migrations
bin/rails db:seed                 # Seed database
bin/rails console                 # Rails REPL
```

## Architecture

### Tech Stack

- **Rails 8.1.2** with Ruby 4.0.1
- **PostgreSQL 16** — primary database; production uses separate databases for cache, queue, and cable
- **Hotwire** (Turbo + Stimulus) — frontend interactivity without heavy JS
- **Tailwind CSS 4** — utility-first styling built via PostCSS
- **esbuild** — JavaScript bundler (ESM output to `app/assets/builds/`)
- **Propshaft** — asset pipeline (replaces Sprockets)
- **Solid Queue** — database-backed background jobs (runs inside Puma via `SOLID_QUEUE_IN_PUMA`)
- **Solid Cache / Solid Cable** — database-backed cache and WebSocket adapter

### Key Infrastructure

**Multiple databases in production**: The app is configured with four separate PostgreSQL databases (`primary`, `cache`, `queue`, `cable`) mapped to `config/database.yml`. In development, only the primary database is used.

**Asset build pipeline**: JS/CSS are built as separate watchers (`bin/dev` runs them in parallel). JavaScript entry point is `app/javascript/application.js`, CSS entry is `app/assets/stylesheets/application.css`. Both output to `app/assets/builds/`.

**Background jobs**: Solid Queue is configured to run within the Puma process (`SOLID_QUEUE_IN_PUMA=1`) for single-server deployments. A separate job process can be run via `bin/jobs`.

**Browser targeting**: `ApplicationController` enforces modern browser requirements — check `config/initializers/` if you need to adjust this.

### Testing

- Framework: **Minitest** with parallel execution (`parallelize(workers: :number_of_processors)`)
- System tests: Capybara + Selenium (screenshots saved on failure in CI)
- CI runs tests against a PostgreSQL 16 Docker container

### Deployment

- **Docker** multi-stage build, production image uses Thruster (HTTP caching proxy) in front of Puma
- **Kamal** for deployment orchestration (`config/deploy.yml`)
- Target: `192.168.0.1` with local Docker registry at `localhost:5555`

### CI (GitHub Actions)

Four jobs run on PRs and pushes to `main`:
1. `scan_ruby` — Brakeman + bundler-audit
2. `lint` — RuboCop (with caching)
3. `test` — MiniTest with Postgres service container
4. `system-test` — Capybara/Selenium (uploads screenshots as artifacts on failure)

## Broker Adapter API References

Each broker has a concrete adapter in `app/services/brokers/`. Always consult the official docs before modifying an adapter.

| Broker | Adapter file | Official API docs |
|--------|-------------|-------------------|
| Zerodha | `zerodha_adapter.rb` | https://kite.trade/docs/connect/v3/ |
| Dhan | `dhan_adapter.rb` | https://dhanhq.co/docs/v2/ |
| Upstox | `upstox_adapter.rb` | https://upstox.com/developer/api-documentation/ |
| Angel One | `angel_one_adapter.rb` | https://smartapi.angelbroking.com/docs |
| Fyers | `fyers_adapter.rb` | https://myapi.fyers.in/docs/ |

### Key adapter notes

**Zerodha (Kite Connect v3)**
- Auth: OAuth flow — `api_key` + `api_secret` → SHA-256 checksum → POST `/session/token` → `access_token`
- `access_token` valid for one trading day only; no refresh endpoint — user must re-login daily
- Auth header: `Authorization: token {api_key}:{access_token}` + `X-Kite-Version: 3`
- Place order: `POST /orders/{variety}` (`variety` = `regular` | `amo` | `co` | `iceberg`)
- Order types: `MARKET`, `LIMIT`, `SL`, `SL-M` — Product types: `MIS`, `CNC`, `NRML`
- Exchange codes: `NSE`, `BSE`, `NFO`, `BFO`, `MCX`, `CDS`, `BCD`

**Dhan (HQ v2)**
- Auth: **No OAuth** — user generates a 24-hour JWT from web.dhan.co → My Profile → Access DhanHQ APIs and pastes it into the account form
- Credentials stored: `access_token` (encrypted) + `extra_credentials["client_id"]`
- Auth headers: `access-token: {token}` + `dhanClientId: {client_id}`
- Place order: `POST /orders` — `requires_oauth?` returns `false`; `connect!` just validates and marks status connected
- Order types: `MARKET`, `LIMIT`, `STOP_LOSS`, `STOP_LOSS_MARKET`
- Product types: `INTRADAY`, `CNC`, `MARGIN`
- Exchange segments: `NSE_EQ`, `BSE_EQ`, `NSE_FNO`, `BSE_FNO`, `NSE_CURRENCY`, `BSE_CURRENCY`, `MCX_COMM`

### Broker form dynamic fields

The `broker-account-form` Stimulus controller (`broker_account_form_controller.js`) shows different credential fields per broker:
- **OAuth brokers** (Zerodha, Upstox, Angel One, Fyers): API Key + API Secret fields
- **Direct token brokers** (Dhan): Client ID + Access Token fields
- `requires_oauth?` on `BaseAdapter` (default `true`) drives the connect flow in `BrokerAccountsController#connect`