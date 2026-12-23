---
name: fill-portfolio
description: Fill or update the Groot portfolio from whatever the owner has, be it a screenshot, PDF, spreadsheet, statement, API response or pasted text, from Gorila, B3, a broker or anywhere else. Use when they send one of these, or ask to import, load or sync their holdings.
---

# /fill-portfolio: from any source to the portfolio

You read the source; `portfolio:preview` and `portfolio:import` check and save it. Run them from the repo root; when the owner runs Groot with Docker (`docker compose ps` lists `app`), follow [Docker](#docker) instead. This is the owner's real money: a number you can't read or a class you can't tell is a question for them, never a guess.

## 1. Read the source

List every holding in it, plus the totals it prints (overall and per class): they are the check in step 3. A screenshot often cuts a list or hides a column, so look for a row cut at the edge, a collapsed group and a count that doesn't match.

Done when every row is either in your list or named as something to ask about.

## 2. Write the JSON

In a temporary file outside the repo:

```json
{
  "holdings": [
    { "asset_class": "national_stocks", "name": "WEGE3", "quantity": 100, "price": 40.15 },
    { "asset_class": "fixed_income", "name": "Tesouro Prefixado", "amount": 12000.50 }
  ]
}
```

- **Fields:** leave out what the source doesn't show, and the portfolio keeps what it has. A new holding needs its `quantity`, or its `amount` in fixed income.
- **Prices:** the app fetches them, and the dollar. The `price` here is the source's, only so the totals can be compared in step 3; the first update after saving replaces it.
- **Classes:** `national_stocks`, `international_stocks`, `real_estate_funds`, `reits`, `crypto`, `fixed_income`, `international_fixed_income`.
- **Currency:** `price` is in dollars for `international_stocks` and `reits`, and in reais for the rest. `amount` is always in reais.
- **Same ticker at several brokers:** one entry with the quantities added up.
- **Fixed income is kept by category, not by bond:** Tesouro Prefixado, CDB/LCI/LCA Prefixado, Tesouro IPCA+, CDB/LCI/LCA IPCA+, CRI/CRA/DEB IPCA+ and CDB/LCI/LCA %CDI, each with no institution and the sum of its bonds. LTN and NTN-F are Tesouro Prefixado, NTN-B is Tesouro IPCA+, and debentures are DEB. `amount` replaces the whole category, so when the source covers only some institutions, ask for the rest. A bond that fits none is a question.
- **Value and only one of quantity and price:** divide to get the other. In reais the price should come out in whole cents, which also confirms both numbers were read right. With the value alone, ask for the quantity.
- **International holdings shown in reais (Gorila):** divide the price by the dollar the preview prints, which is the current one after `bin/rails portfolio:update_prices`.
- **Tickers ending in 11:** most are real estate funds, but units (KLBN11, SANB11, TAEE11) are `national_stocks`, and ETFs (IVVB11, BOVA11) are a question for the owner, as below.
- **Ask where it goes:** BDRs and ETFs traded in reais, because the international classes are priced in dollars; investment funds, pensions and cash, because they have no class.

## 3. Preview

```sh
bin/rails portfolio:preview FILE=<path>
```

It saves nothing. Each holding comes marked `novo`, `alterado`, `igual` or `não citado`.

- Compare the totals with the source's. Prices from different moments explain a small difference; anything else is a misread number or a missing holding.
- A `novo` that resembles a `não citado` is usually the same holding under another name. Use the name the portfolio already has.

Done when every difference from the source is explained.

## 4. Get the owner's go-ahead

Show, in Portuguese, what will be saved, the difference in the totals, and your questions together. A `não citado` stays in the portfolio: if it was sold, they remove it in the app. Wait for the answer; if it changes the JSON, preview again.

## 5. Back up and save

```sh
sqlite3 storage/development.sqlite3 ".backup storage/before-import-$(date +%Y%m%d-%H%M%S).sqlite3"
bin/rails portfolio:import FILE=<path>
bin/rails portfolio:update_prices
```

The last one names the tickers it couldn't find: a misread ticker, or one the owner has to price by hand in the app. Delete the JSON, then report what was saved, what was left out and why, and the backup's path.

## Docker

The steps are the same, but the portfolio is in the container, so the tasks run there:

```sh
docker compose exec -T app sh -c 'cat > tmp/portfolio.json' < <path>
docker compose exec app bin/rails portfolio:preview FILE=tmp/portfolio.json
```

To save, download a backup with `curl -fsSo storage/before-import-$(date +%Y%m%d-%H%M%S).json.gz http://localhost:4100/backup`, then run `portfolio:import` and `portfolio:update_prices` the same way. Delete the JSON in the container too: `docker compose exec app rm tmp/portfolio.json`.
