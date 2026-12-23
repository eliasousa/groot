# AGENTS.md

Groot tells one person where to put each month's investment, following the "Diagrama do Cerrado" method. Rails 8.1, Ruby 4.0.10, SQLite, Hotwire + Tailwind (importmap, no JS build). It runs on the owner's machine: no sign-in, and the server only answers on localhost unless the owner opens it to their network. Others self-host it with Docker (`compose.yml`), which is the only place production mode is used.

`docs/requirements.md` (Portuguese) is the source of truth for scope. Read the relevant section before implementing a feature. `README.md` (English) is for who runs and uses the app: update it when either changes. Bring only what this product needs, and keep it simple.

## Commands

```sh
bin/dev                                  # http://localhost:4100, with the Tailwind watcher
bin/rspec spec/models/holding_spec.rb:9  # single file / example
COVERAGE=true bin/rspec                  # full suite with the 100% coverage gate
bin/rubocop -A                           # Ruby lint
bundle exec erb_lint --lint-all          # ERB lint
bin/ci                                   # every gate
docker compose up -d --build             # the self-hosted app; its data stays in a volume, apart from storage/
```

The owner's real portfolio is in the `groot_storage` Docker volume, and the `storage/before-*` files are backups of it. Never reset, seed or experiment on them, and never run `docker compose down -v`: `storage/development.sqlite3` is there to try things out. While the container is up it has port 4100, so develop on another one: `PORT=4101 bin/dev`.

## Quality gates (`bin/ci`)

- 100% line and branch coverage over `app/` and `lib/`.
- Bullet raises on N+1 queries and missing translations raise. UI text is pt-BR and lives in the locale files.
- A new or changed screen has a system spec walking it once, with its variations in request specs.

## Code

- Behavior lives on the models and reads like the domain; controllers load, call and render. Complex processes are plain objects namespaced under the model and reached through one of its methods.
- A holding (`Holding`) is what the UI calls "ativo". Rails keeps `asset_path` and `/assets` for static files, so the model can't be called `Asset`.
- The seven classes are fixed and live in `AssetClass`, not in a table.
- Numbers are decimals, not cents, because prices and quantities need up to 8 places; `LocalizedDecimal` reads them as people type them. Money is rounded only when a purchase is priced.
- `Quotes` is the only code that reaches the network, and specs block it: `stub_quotes` says what it answers.
- Migrations are created with the generator, never by hand.
- Comments only explain a non-obvious flow.

## Interface

- Only semantic tokens (`bg-surface`, `text-ink`, `bg-primary`…) from `app/assets/tailwind/application.css`; never raw colors. The dark theme follows the system with the same markup.
- Lucide icons, always beside a word. Controls are at least `min-h-touch`, and screens are designed at 390px first.
- Copy addresses the reader as "você", in sentence case, with no emoji. Buttons start with an infinitive ("Salvar"), loading labels use the gerund ("Salvando…"), and errors say what to do. Say each thing once.
