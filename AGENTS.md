# AGENTS.md

Groot has two areas, each with its own menu. **Investimentos** tells one person where to put each month's investment, following the "Diagrama do Cerrado" method. **Dia a dia** brings what goes in and out of their accounts and cards, learns its categories and follows the month's budget. Rails 8.1, Ruby 4.1.0, SQLite, Hotwire + Tailwind (importmap, no JS build). It runs on the owner's machine: no sign-in, and the server only answers on localhost unless the owner opens it to their network. Others self-host it with Docker (`compose.yml`), which is the only place production mode is used.

`README.md` (English) is for who runs and uses the app: update it when what it says changes. Bring only what this product needs, and keep it simple. Out of scope:

- **Investimentos:** buying or selling for real, suggesting what to sell, recommending holdings, connecting to a broker, and working out returns, dividends or taxes.
- **Dia a dia:** a calendar beyond the bills to pay, analysis reports and charts, and making payments or transfers.
- **Both:** other users.

## Commands

```sh
bin/dev                                  # http://localhost:4100, with the Tailwind watcher
bin/rspec spec/models/holding_spec.rb:9  # single file / example
COVERAGE=true bin/rspec                  # full suite with the 100% coverage gate
bin/record_gifs spec/system/x_spec.rb    # system specs as phone and desktop GIFs in tmp/recordings (needs ffmpeg)
bin/rubocop -A                           # Ruby lint
bundle exec erb_lint --lint-all          # ERB lint
bin/ci                                   # every gate
bin/rails sample:load                    # made-up banks for Dia a dia, only in development and with no bank connected
docker compose up -d --build             # the self-hosted app; its data stays in a volume, apart from storage/
```

The owner's real portfolio is in the `groot_storage` Docker volume, and the `storage/before-*` files are backups of it. Never reset, seed or experiment on them, and never run `docker compose down -v`: `storage/development.sqlite3` is there to try things out. While the container is up it has port 4100, so develop on another one: `PORT=4101 bin/dev`.

## Quality gates (`bin/ci`)

- 100% line and branch coverage over `app/` and `lib/`.
- Bullet raises on N+1 queries and missing translations raise. UI text is pt-BR and lives in the locale files.
- A new or changed screen has a system spec walking it once, with its variations in request specs. Its phone and desktop recordings go in the pull request, and `bin/check_recordings` fails there without them. Look at each GIF before attaching it: every step has to be in it. When one is missing, fix the spec, not the recorder.
- To attach them, write the body with the local paths, `![Alt](tmp/recordings/x_mobile.gif)`, and give each one to `gh pr create --body-file … --attach tmp/recordings/x_mobile.gif`, which uploads it and rewrites the link. It needs `gh` 2.99 or later.

## Code

- Behavior lives on the models and reads like the domain; controllers load, call and render. Complex processes are plain objects namespaced under the model and reached through one of its methods.
- A holding (`Holding`) is what the UI calls "ativo". Rails keeps `asset_path` and `/assets` for static files, so the model can't be called `Asset`.
- The seven classes are fixed and live in `AssetClass`, not in a table.
- In Investimentos numbers are decimals, not cents, because prices and quantities need up to 8 places; `LocalizedDecimal` reads them as people type them. Money is rounded only when a purchase is priced.
- `Holding::Valuation` compares a Brazilian stock with its fair price (Graham's formula, or typed by hand). It only informs: it never enters the score or the suggestion. Yahoo mixes what a unit earns with what a share does, so only tickers of shares are asked for.
- In Dia a dia money is in integer cents (`_cents`), negative when it goes out. An entry counts in the month of `counted_on`, which for an installment isn't the day of the purchase.
- An entry comes from Pluggy, Organizze, an OFX file or the owner's typing, and `Entry::Matcher` keeps what comes from more than one as a single entry. `external_id`, `organizze_id` and `ofx_id` say who knows it; with none of them it was typed, and only then can it be edited. Dia a dia works without a bank connected.
- An entry has a category only after the owner confirms it. What the app thinks is an `Entry::Proposal`, worked out on the spot by `Entry::Learning`; it is stored only at confirmation, to measure how often it was right.
- What repeats, every month or in installments, is carried by its last entry: `repeats_on` is the day of the next one, which `Entry::Repetition` writes when a page of Dia a dia is opened on that day or later. Nothing is written ahead. A connected bank brings the next ones itself, so what it recognizes stops repeating.
- `Reconciliation` ("conferir") compares what was typed with a bill or a statement, for accounts with no bank. `Reconciliation::Upload` reads the file with rules that are for any bank: never add one for a single bank. Nothing is stored until the owner chooses: the rows go signed in the page and are compared again when adjusting. What it launches counts as typed.
- `Category.transfer` and `Category.bill_payment` are neither income nor spending.
- Only `Quotes`, `Pluggy::Client`, `Organizze::Client` and `Entry::Guesser` reach the network, and specs block it: `stub_quotes`, `stub_fundamentals` and `stub_bank` say what the first two answer. The guesser sends descriptions, amounts, categories and examples, never balances, accounts or card numbers.
- Bank credentials are encrypted in the database and never go into the backup, the logs or a page.
- A controller belongs to an area: `EverydayController` is the base for Dia a dia, and the others are Investimentos. The root opens the last one used.
- Migrations are created with the generator, never by hand.
- Comments only explain a non-obvious flow.

## Interface

- Only semantic tokens (`bg-surface`, `text-ink`, `bg-primary`…) from `app/assets/tailwind/application.css`; never raw colors. The dark theme follows the system with the same markup.
- Lucide icons, always beside a word. Controls are at least `min-h-touch`, and screens are designed at 390px first.
- Copy addresses the reader as "você", in sentence case, with no emoji. Buttons start with an infinitive ("Salvar"), loading labels use the gerund ("Salvando…"), and errors say what to do. Say each thing once.
