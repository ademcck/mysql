<div align="center">

# mysql

**A MySQL or MariaDB database in [Kolay](https://github.com/ademcck/kolaylang), used like the built-in `sqlite`.**

[Guide](docs/guide.md) · [Example](examples/shop.kly) · [For AI tools](docs/llm.md)

</div>

```
import mysql

struct User { id: int, name: str, age: int? }

let db = mysql.open()?                       // the address is in the setting DATABASE_URL
let limit = 18
let adults: List<User> = db.query("select * from users where age >= {limit}")?
let id = db.insert("users", ["name": "Ada"])?
```

Changes that count together:

```
db.transaction(t => {
    t.run("update accounts set amount = amount - {sum} where id = {from}")?
    t.run("update accounts set amount = amount + {sum} where id = {to}")?
})?
```

## Install

```sh
kolay add ademcck/mysql --allow net,env
```

It needs `net` to reach the database and `env` to read its address. It needs Kolay 0.11 or newer and nothing else, no C library and no other program. The tests run with MySQL 8.0 and 9.7 and with MariaDB 10.11.

Put the address into a file named `.env` in the folder where you run your program, and never into git:

```sh
DATABASE_URL=mysql://user:password@host/database
```

## What you can rely on

- **Values never become a part of the query.** What is in `{}` is sent beside it. A query that was put together somewhere else does not compile.
- **Exact numbers stay exact.** A `decimal` column, such as a price, is never silently turned into a `float`.
- **Nothing is cut off to make it fit.** A text that is too long for its column is an error, also on servers that are set up to shorten it.
- **Encrypted, and the server is checked.** Only a database on your own computer is reached without encryption, or one where you ask for it with `?ssl-mode=disabled`.
- **The password stays secret.** It is not in errors and not in a printed value, and it is never sent readable over an open network.
- **Made for web servers.** Many tasks can use one `Db`. It keeps a few connections open, replaces lost ones, and stops commands that take too long.

## What is not there yet

- `load data local`, which would let a server ask for files of your computer
- Reading a large result piece by piece, all rows come at once
- The ways of signing in called `ed25519`, `parsec`, `gssapi` and `pam` of MariaDB, and signing in with a certificate

## Tests

They need `openssl` and `mysqld` or `mariadbd`, and start a server of their own:

```sh
cd tests
sh server.sh /tmp/mysql-test            # prints the two settings to use
kolay test main.kly
```

## License

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you like.
