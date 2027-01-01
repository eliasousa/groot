# Groot

[![CI](https://github.com/eliasousa/groot/actions/workflows/ci.yml/badge.svg)](https://github.com/eliasousa/groot/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-17753d)](LICENSE)

You have money to invest this month. Groot tells you where to put it.

You say how much you want in each asset class and score what you own. Groot compares that with what you have today and says what to buy, how much of each, and what is left over. It is made for investors in Brazil: values are in reais and the interface is in Portuguese.

It also follows your day to day: it brings what goes in and out of your bank accounts and cards, learns how you categorize it, and shows how much of each month's budget is left. This part is optional.

Groot is inspired by the *Diagrama do Cerrado*, the method taught by AUVP. It is an independent project, not a copy of their tool, and has no connection with them. It does the math with your own goals and scores, and is not investment advice.

| Where to invest | Your portfolio | Your month | What to review |
|---|---|---|---|
| ![What to buy with R$ 5,000, and how much of each](docs/screenshots/contribution.png) | ![The total and each class next to its goal](docs/screenshots/portfolio.png) | ![What is left of the budget and what waits for you](docs/screenshots/overview.png) | ![New entries, already with the category they should have](docs/screenshots/review.png) |

The data in these pictures is made up.

## Run it

1. Install [Git](https://git-scm.com/downloads) and [Docker](https://docs.docker.com/get-docker/) with Compose, which Docker Desktop already includes. Leave Docker running.
2. In a terminal, download Groot and start it. The first time takes a few minutes.

   ```sh
   git clone https://github.com/eliasousa/groot.git
   cd groot
   docker compose up -d --build
   ```

3. Open <http://localhost:4100>. There is no account to create.

After that, Groot starts together with Docker, also when the computer restarts. If the page doesn't open, `docker compose logs app` says why.

*Investimentos* is ready to use. *Dia a dia* starts from your bank entries: see [Follow your day to day](#follow-your-day-to-day).

## Use it

1. **Add what you own.** In *Carteira*, choose *Adicionar ativo*. For stocks, funds, REITs and crypto, type the ticker and the quantity, and Groot fetches the price. For fixed income, type a name and what it is worth today in reais.
2. **Set your goals.** In *Metas*, say what percentage you want in each class. They must add up to 100%.
3. **Score each holding.** Open it from *Carteira*. Stocks, funds and REITs get their score from yes or no questions: a yes adds 1 point and a no takes 1 away. For crypto, fixed income and ETFs, you type the score. Only what scores above zero is suggested. You can change the questions in *Perguntas*.
4. **Ask where to invest.** In *Aporte*, type the amount and choose *Calcular*. This changes nothing in your portfolio.
   For Brazilian stocks, it also says if the price is low, fair or high next to the *preço justo* of Graham's formula, √(22.5 × earnings per share × book value per share), where up to 10% away is fair. This is only for you to know: it doesn't change the score or the suggestion. If you would rather not buy something this time, choose *Deixar de fora* and the rest is calculated again. For units, ETFs and BDRs, type the *preço justo* yourself when you open the holding.
5. **Buy, then record it.** Groot doesn't buy anything: do that at your broker, then come back and choose *Registrar na carteira*. The purchases go into your portfolio and into *Histórico*, where you can undo the last one.

Next month, start from step 4.

To show Groot to someone without showing how much you have, choose *Esconder valores* at the top. The amounts disappear, on that device, until you choose *Mostrar valores*.

Groot splits the money among all the classes below their goals and, inside each one, among the holdings below their ideal share. The more one lacks, the more it gets.

### Fill it from a screenshot or a statement

With [Claude Code](https://claude.com/claude-code) open in this folder, type `/fill-portfolio` and give it a screenshot, a spreadsheet or a statement from your broker. It shows you what will change before saving anything.

## Follow your day to day

Choose *Dia a dia* at the top. It opens in *Início*, which shows what needs you and how the month is going.

1. **Bring your entries.** [Connect your banks](#connect-your-banks) and they come in by themselves, or [do without it](#without-connecting-a-bank), with statements and what you type.
2. **Bring what you already categorized (optional).** If you use Organizze, *Conexões* can import the last 24 months of the accounts you choose, so Groot starts out knowing your categories.
3. **Review.** *Revisar* shows what is new in three groups: what Groot is certain of, what it suggests, and what it doesn't know. Nothing is confirmed without you, and each confirmation teaches it.
4. **Follow the budget.** *Orçamento* splits the month's salary among your categories, by percentages you can change, and shows what is left in each one.
5. **Remember the bills (optional).** *Contas a pagar* (under *Mais* on a phone) keeps what you pay every month. *Início* reminds you when one is due, until its payment comes from the bank or you say you paid it. It never counts as spending.

With a bank connected, new entries come in by themselves while Groot is running. When it asks for a new authorization, *Início* and *Revisar* tell you.

### Connect your banks

Groot reads your banks through Open Finance, with [Pluggy Passport](https://passport.pluggy.ai) (it used to be called Meu Pluggy). It is [free to read your own data](https://passport.pluggy.ai/en/api-guide). You authorize each bank in the bank's own app or site, and your bank password never goes through Groot.

In Pluggy Passport:

1. Create your account at [passport.pluggy.ai](https://passport.pluggy.ai) and connect your banks.
2. Open [*Acesso à API*](https://passport.pluggy.ai/en/acesso-api). If it asks, verify your CPF and create a personal team.
3. Choose the banks to share and create the access.
4. Copy the **Client ID** and the **Client Secret**, and keep them in a password manager. The secret is shown only once.
5. On the same page, wait until each bank is available in the API and copy its **itemId**, which is under the bank's name. The IDs shown in other parts of Passport don't work here.

In Groot:

1. Choose *Dia a dia* → *Conexões* (under *Mais* on a phone) → *Conectar banco*.
2. Fill in whose accounts these are, the Client ID, the Client Secret and the itemIds, one per line.
3. Choose *Salvar*. Groot reads the banks right away, and each one appears with its accounts and when it was last updated.

*Revisar* starts with the entries of the current month. The older ones are in *Lançamentos*, and don't ask to be reviewed.

- **Someone else's accounts:** they create their own Passport account and access, and you add it with *Conectar banco* again. Each access only reads the banks of who owns it.
- **One more bank:** connect it in Passport and add it to the access there, because it isn't shared by itself. Then add its itemId to the others in *Conexões* → *Editar acesso*.
- **A bank asks for a new authorization:** open Passport, choose the bank and authorize it again. What Groot already has stays.
- **Pluggy refuses the access:** generate a new secret in *Acesso à API* and type it in *Conexões* → *Editar acesso*. Pluggy's secrets [expire](https://docs.pluggy.ai/docs/authentication), in general 180 days after they are generated.

To see the screens before connecting a bank, there are made-up ones: see [Develop](#develop).

### Without connecting a bank

First, add each account or card in *Conexões* → *Adicionar conta ou cartão*. If there is none yet, Groot asks for it when you start. Then use either way, or both:

- **Import a statement.** In your bank's site or app, download the statement in the OFX format. In *Lançamentos*, choose *Importar extrato*, the file and its account. What it brings goes to *Revisar*. The days may overlap with the last file: what is already in Groot doesn't come in again.
- **Type an entry.** In *Lançamentos*, choose *Lançar*. It is good for cash and for what you don't want to wait for. If it shows up later in a statement or from the bank, with the same amount and about the same day, the two become one.
- **Let it repeat.** When typing or editing an entry, choose *Todo mês* or *Em parcelas*. Groot writes the next one when its day comes. What you change in the last one goes on to the next ones, and choosing *Não* or removing it ends them.

To check what you typed, choose *Conferir* in *Lançamentos* and give it the bill or the statement, in PDF, OFX or CSV. It shows what is missing, what has another amount and what only Groot has, and changes only what you choose. The file is read on your machine and isn't kept. A PDF with no text in it, such as a scanned one, can't be read.

You can also do this along with a connected bank, except for *Conferir*. Balances and card bills only show for connected banks. If you connect the bank of one of these accounts later, Groot recognizes it by the entries they have in common.

### Guesses from Claude

For places you never categorized, Groot can ask Claude for a guess. It is off until you put an [API key](https://platform.claude.com) in the `.env` file and run `docker compose up -d` again. The use of the key is billed to you by Anthropic.

```sh
ANTHROPIC_API_KEY=sk-ant-...
```

## Your data

Everything is stored on your machine, in a Docker volume. What leaves it:

- **Yahoo Finance** gets the tickers, to answer with prices and with what the companies earn and own.
- **Pluggy** gets your access, if you connect a bank. It is who reads the bank and gives the entries to Groot.
- **Organizze** gets your e-mail and token when you import from it. Groot doesn't keep them.
- **Anthropic** gets the description and amount of new entries, your categories and some examples, if you set the key. Never balances, or account and card numbers.

### Back up and restore

At the end of *Carteira*, choose *Baixar backup* to download everything in the app as one small file. In *Dia a dia*, it is at the end of *Conexões*. Keep it somewhere safe. The bank credentials are not in it, so on another machine you type them again.

To put it back, on this machine or on another one, choose *Restaurar backup* and pick the file. It **replaces everything** in the app, and asks before doing it.

### Update

```sh
bin/update
```

This backs up your database to `storage/` first, pulls the latest code, rebuilds the container, and checks that the database and its links are intact after migrating. It keeps the last 3 backups in `storage/`, and prints the steps to restore the latest one if anything fails.

### Stop

`docker compose down` stops Groot and keeps your data. Adding `-v` **deletes your portfolio** too.

## Open it from your phone or another computer

Groot has no login: whoever reaches the address can see and change everything in it, your bank entries included. That is why it only answers on the machine it runs on. Open it only to a network you trust, and never to the internet.

### With Tailscale

[Tailscale](https://tailscale.com) puts your devices in a private network, wherever they are. Create a file called `.env` in this folder with the machine's name in it:

```sh
GROOT_HOSTS=my-server.example.ts.net
```

Then restart Groot and let Tailscale forward the port:

```sh
docker compose up -d
tailscale serve --bg --tcp 4100 tcp://127.0.0.1:4100
```

Open `http://my-server.example.ts.net:4100` on any of your devices. It keeps working after a reboot. To undo it, run `tailscale serve --tcp=4100 off`.

### On your home network

Create a file called `.env` in this folder with the machine's address, which has to be a fixed one:

```sh
GROOT_BIND=192.168.0.10
# Only if you open it by name instead of by address:
GROOT_HOSTS=my-server.local
```

Run `docker compose up -d` again and open `http://192.168.0.10:4100` on the other device. From then on, use that address on this machine too.

### Install it on an iPhone

Open the address in Safari, choose *Share* → *Add to Home Screen* and, if it appears, leave *Open as Web App* on. Groot gets its own icon and opens without the browser's bars. It still needs to reach the machine Groot runs on: with Tailscale, keep it connected on the phone.

## Develop

You need Ruby 4.1.0. `bin/setup` installs the rest, prepares the database and opens the app at <http://localhost:4100>. After the first time, `bin/dev` is enough. This portfolio is in `storage/development.sqlite3`, apart from the one in Docker. If that one is running, use another port: `PORT=4101 bin/dev`. To try *Dia a dia* with made-up banks, run `bin/rails sample:load`.

`bin/ci` runs the linters, the security checks and the tests, with 100% coverage. The conventions and what is out of scope are in [AGENTS.md](AGENTS.md).

## Contribute

Found a bug or have an idea? [Open an issue](https://github.com/eliasousa/groot/issues), in English or Portuguese, and leave your own amounts, accounts and credentials out of it. Before a big change, open one too, so we agree on it first: Groot is kept small on purpose.

For a pull request, make sure `bin/ci` passes. The system tests need Chrome or Chromium. Write it in English and fill in the [template](.github/pull_request_template.md) that GitHub shows: what changes, the evidence that it works, and what could go wrong when it is merged. To report a vulnerability, see [SECURITY.md](SECURITY.md).

If it changes what is on the screen, it also needs a system spec that walks through the change, and its recordings in the description, on a phone and on a desktop. You need [ffmpeg](https://ffmpeg.org) to make them:

```sh
bin/record_gifs spec/system/goals_spec.rb   # the GIFs go to tmp/recordings
```

Drag the two files into the description. A check on the pull request fails while the spec or the recordings are missing.

## License

[MIT](LICENSE).
