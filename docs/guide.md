# Guide

## The address

```
mysql://user:password@host:3306/database
```

Without `mysql.open("...")` the address comes from the setting `DATABASE_URL`, which can be in the file `.env`. Characters such as `@ : / ? # %` in the password are written with `url.encode(password)`.

| At the end of the address | |
|---|---|
| `?ssl-mode=disabled` | No encryption. Only for a network in which nobody else can read along, such as between containers. |
| `?ssl-mode=required` | Encrypt also on your own computer. |
| `?socket=/run/mysqld/mysqld.sock` | Reach the server on this computer through a file. |

The certificate of the server is always checked. If it is not signed by a known authority, as at Amazon RDS or on a server of your own, give it: `mysql.open(trust: fs.read("ca.pem")?)`.

## Types

| Column | Read it as |
|---|---|
| `int`, `bigint`, `year` and so on | `int`. A `bigint unsigned` above 9223372036854775807 only as `str` |
| `bool`, `tinyint(1)`, `bit(1)` | `bool` or `int` |
| `decimal` | `str`, which is exact, or `int` if it is whole. For a `float` write `price + 0e0` in the query |
| `float`, `double` | `float` |
| `char`, `varchar`, `text`, `enum` | `str`, an `enum` of yours, or a struct or list if json is in it |
| `json` | Your own struct or list, or `json.Value` |
| `binary`, `blob` | `List<byte>` |
| `date`, `datetime`, `timestamp` | `date.Date` or `str` |
| `time` | `str`, as `10:30:00` |

`sum(...)` and `avg(...)` give a `decimal`. Every type can be read as `str`. A column that can be null needs `T?` or a field with a default.

## Dates

`datetime` has no time zone in MySQL. This package always writes and reads it in UTC, so the same moment comes back. A `date` column has only a day. `insert` knows the columns and stores the day as you see it. In a query nobody knows what the column is, so say what you mean when a day begins in another time zone:

```
let today = date.today("Europe/Istanbul")
db.query("select * from visits where day = {today.format("%Y-%m-%d")}")?         // date
db.query("select * from visits where at >= {today.to_zone("UTC")?}")?            // datetime, timestamp
```

## Transactions

If the function fails, everything it changed through `t` is undone. Two things are special in MySQL:

- Commands that change tables, such as `create table`, end a transaction. That is reported as an error, and the changes before it stay.
- If two transactions wait for each other, MySQL undoes one of them. `mysql.code("{e}")` is 1213 then, and the transaction can simply be run again.

## Steps

```
db.migrate([
    "create table notes (id int auto_increment primary key, body text)",
    "alter table notes add column done bool",
])?
```

Each step runs once and is remembered in the table `_steps`. Never change one that has run, add a new one at the end. Write one command in each step: MySQL cannot undo changes of tables, so a step that fails in the middle would stay half done.

## Errors

`mysql.code("{e}")` gives the number of an error: 1062 is a value that already exists, 1451 and 1452 are links between tables, 1406 is a text that is too long, 1045 is a wrong password.
