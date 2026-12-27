# The package `mysql` for MySQL and MariaDB

For AI tools that write Kolay. Read [Kolay's own page](https://github.com/ademcck/kolaylang/blob/main/docs/llm.md) first. Add the package with `kolay add ademcck/mysql --allow net,env`.

```
import mysql

struct User { id: int, name: str, age: int? }

let db = mysql.open()?                                                 // DATABASE_URL, also from .env
db.migrate(["create table users (id int auto_increment primary key, name varchar(100) not null, age int)"])?   // one command in each step
let id = db.insert("users", ["name": "Ada"])?                          // gives the new number
let limit = 18
let adults: List<User> = db.query("select * from users where age >= {limit}")?
let user: User? = db.one("select * from users where id = {id}")?       // none if there is no row
let count: int = db.one("select count(*) from users")?
let changed = db.run("update users set age = {limit} where id = {id}")?
db.transaction(t => {                                                  // all or nothing, use 't' inside
    t.run("delete from users where id = {id}")?
})?
```

- Never put quotes around `{}` and never write `?` for a value.
- `decimal` columns, `sum` and `avg` are read as `str` (or `int` if whole). For a `float` write `avg(price) + 0e0`.
- `datetime` is stored in UTC. To compare a `date` column write `{d.format("%Y-%m-%d")}`.
- Do not create tables inside a transaction, MySQL ends it.

## All functions

```
mysql.open(url: str = "", size: int = 10, timeout: float = 30.0, wait: float = 10.0, trust: str = "") -> Db!
mysql.code(error: str) -> int                       // mysql.code("{e}") == 1062 is a value that already exists, 1213 a deadlock
struct mysql.Db
    .run(self, q: sql.Query) -> int!
    .query<T>(self, q: sql.Query) -> List<T>!
    .one<T>(self, q: sql.Query) -> T!
    .raw<T>(self, text: str) -> List<T>!
    .insert<T>(self, table: str, row: T) -> int!
    .script(self, text: str) -> void!
    .transaction(self, work: fn(Session) -> void!) -> void!
    .tables(self) -> List<str>!
    .migrate(self, steps: List<str>, name: str = "app") -> int!
    .close(self)
struct mysql.Session                                // the 't' of a transaction
    .run  .query  .one  .raw  .insert  .script      // as above
```
