# Security

Groot keeps bank entries and the credentials to read them, so please don't report a vulnerability in a public issue.

[Report it in private](https://github.com/eliasousa/groot/security/advisories/new) on GitHub instead. Say what someone could do with it and how to reproduce it, with made-up data: never send your own database, backup or credentials.

Fixes go to the `main` branch, which is the only version supported.

Groot has no login on purpose: whoever reaches its address can use it. This is not a vulnerability by itself, and the README says [how to open it only to a network you trust](README.md#open-it-from-your-phone-or-another-computer). A way for another site or network to reach it without the owner opening it is one.
