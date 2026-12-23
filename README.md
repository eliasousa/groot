# Groot

You have money to invest this month. Groot tells you where to put it.

You say how much you want in each asset class and score what you own. Groot compares that with what you have today and says what to buy, how much of each, and what is left over. It is made for investors in Brazil: values are in reais and the interface is in Portuguese.

Groot is inspired by the *Diagrama do Cerrado*, the method taught by AUVP. It is an independent project, not a copy of their tool, and has no connection with them. It does the math with your own goals and scores, and is not investment advice.

## Run it

You need [Docker](https://docs.docker.com/get-docker/) with Compose, which Docker Desktop already includes.

```sh
git clone https://github.com/eliasousa/groot.git
cd groot
docker compose up -d --build
```

Open <http://localhost:4100>. The first build takes a few minutes. After that, Groot starts together with Docker.

## Use it

1. **Add what you own.** In *Carteira*, choose *Adicionar ativo*. For stocks, funds, REITs and crypto, type the ticker and the quantity, and Groot fetches the price. For fixed income, type a name and what it is worth today in reais.
2. **Set your goals.** In *Metas*, say what percentage you want in each class. They must add up to 100%.
3. **Score each holding.** Open it from *Carteira*. Stocks, funds and REITs get their score from yes or no questions: a yes adds 1 point and a no takes 1 away. For crypto, fixed income and ETFs, you type the score. Only what scores above zero is suggested. You can change the questions in *Perguntas*.
4. **Ask where to invest.** In *Aporte*, type the amount and choose *Calcular*. This changes nothing in your portfolio.
5. **Buy, then record it.** Groot doesn't buy anything: do that at your broker, then come back and choose *Registrar na carteira*. The purchases go into your portfolio and into *Histórico*, where you can undo the last one.

Next month, start from step 4.

There are two ways to split the money, and you choose one in *Aporte*:

- **Regra da AUVP** starts with the class that lacks the most money and buys only its best scored holding. When that class reaches its goal, it moves on to the next.
- **Proporcional** splits the money among all the classes below their goals and, inside each one, among the holdings that lack the most.

### Fill it from a screenshot or a statement

With [Claude Code](https://claude.com/claude-code) open in this folder, type `/fill-portfolio` and give it a screenshot, a spreadsheet or a statement from your broker. It shows you what will change before saving anything.

## Your data

Everything stays on your machine, in a Docker volume. Only the tickers leave it, to fetch prices from Yahoo Finance.

### Back up

```sh
docker compose stop
docker compose cp app:/rails/storage ./groot-backup
docker compose start
```

Keep the `groot-backup` folder somewhere safe. If it already exists, rename it before making another one.

### Restore

This replaces the portfolio in the app with the one in `groot-backup`:

```sh
docker compose stop
docker compose run --rm --user root -v ./groot-backup:/backup app sh -c 'test -f /backup/production.sqlite3 && rm -f storage/* && cp /backup/* storage && chown rails:rails storage/*'
docker compose start
```

### Update

Back up first, then:

```sh
git pull
docker compose up -d --build
```

### Stop

`docker compose down` stops Groot and keeps your data. Adding `-v` **deletes your portfolio** too.

## Open it from your phone or another computer

Groot has no login: whoever reaches the address can see and change your portfolio. That is why it only answers on the machine it runs on. Open it only to a network you trust, such as your home or a private network like [Tailscale](https://tailscale.com), and never to the internet.

Create a file called `.env` in this folder with the machine's address on that network:

```sh
GROOT_BIND=192.168.0.10
# Only if you open it by name instead of by address:
GROOT_HOSTS=my-server.local
```

Run `docker compose up -d` again and open `http://192.168.0.10:4100` on the other device. From then on, use that address on this machine too.

## Develop

You need Ruby 4.0.10. `bin/setup` installs the rest, prepares the database and opens the app at <http://localhost:4100>. After the first time, `bin/dev` is enough. This portfolio is in `storage/development.sqlite3`, apart from the one in Docker.

`bin/ci` runs the linters, the security checks and the tests, with 100% coverage. The conventions are in [AGENTS.md](AGENTS.md) and the scope is in [docs/requirements.md](docs/requirements.md), in Portuguese.

## License

[MIT](LICENSE).
