# Groot

Diz onde investir o próximo aporte, pelo método do Diagrama do Cerrado. O escopo está em [docs/requirements.md](docs/requirements.md).

## Usar

```sh
bin/setup
```

Instala o que falta, prepara o banco e abre o app em <http://localhost:4100>. Depois da primeira vez, basta `bin/dev`.

A carteira fica em `storage/development.sqlite3`. Para fazer uma cópia de segurança, pare o app e copie esse arquivo.

## Desenvolver

`bin/ci` roda o lint, as verificações de segurança e os testes, com 100% de cobertura. As convenções estão em [AGENTS.md](AGENTS.md).
