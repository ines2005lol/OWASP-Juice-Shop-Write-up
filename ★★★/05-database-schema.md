# Database Schema

- **Difficulty:** ⭐⭐⭐
- **Category:** Injection
- **Date solved:** 2026-12-02

## The goal

Exfiltrate the **entire database schema** (every table's definition) via SQL
injection, using the product search.

## Background

The product search endpoint is `GET /rest/products/search?q=<term>`. A **UNION**
SQL injection lets me bolt a second `SELECT` onto the original query so its rows
come back in the normal search results. To make that work I need three things,
which the steps below each uncover:

1. where exactly my input lands in the query,
2. how many columns the original query returns, and
3. a table that contains the schema.

## What I did

### Step 1: Break the query with a single quote — and read the error

I searched for `test'` (a lone single quote). The server returned
**500 Internal Server Error**, and the error helpfully leaked the actual SQL:

```
SQLITE_ERROR: near "'%'": syntax error
SELECT * FROM Products
WHERE ((name LIKE '%test%' OR description LIKE '%test%') AND deletedAt IS NULL)
ORDER BY name
```

![q=test' returning a 500 that leaks the SQL query](../screenshots/05-database-schema/quote-error.png)

**Why this matters.** This one request tells me everything I need:

- The database is **SQLite** (`SQLITE_ERROR`).
- My input is dropped **inside** `name LIKE '%<here>%'`, and the whole condition
  is wrapped in **two parentheses** `(( ... ))`.
- So to break out cleanly I must close the string **and** both parens: `'))`,
  and comment out the leftover tail (` AND deletedAt IS NULL) ORDER BY name`)
  with `--`.

### Step 2: Confirm the search still works (the `%` context)

`%` is the SQLite **LIKE wildcard**, but in a URL `%` is special, so it has to be
written URL-encoded as `%25`. I searched `test%25` (i.e. `test%`) and got a
normal **200 OK** with products back:

![q=test%25 returning normal results](../screenshots/05-database-schema/percent-baseline.png)

**Why this matters.** It confirms my input really is sitting inside a `LIKE`
pattern (the `%` is accepted as a wildcard, not an error), and gives me a working
baseline query to attach my UNION to.

### Step 3: UNION onto `sqlite_schema` with the right column count

I sent this as `q`:

```sql
test')) UNION SELECT 1,2,3,4,5,6,7,8,sql FROM sqlite_schema--
```

(URL-encoded, so spaces become `+` / `%20`.) It returned **200 OK** with extra
rows:

![UNION SELECT against sqlite_schema returning the schema](../screenshots/05-database-schema/union-schema.png)

**Why 9 columns?** A `UNION` can only glue together two `SELECT`s that return the
**same number of columns**. The original query is `SELECT * FROM Products`, and
the Products table has **9 columns** (id, name, description, price, deluxePrice,
image, createdAt, updatedAt, deletedAt). If I use the wrong count, SQLite errors
with *"SELECTs ... do not have the same number of result columns"*. So my
injected `SELECT` must list exactly 9 values.

**Why the numbers 1–8?** They're just placeholders. Putting a number in each slot
shows me which output field maps to which position (id←1, name←2, … updatedAt←8),
so I know where my real data will appear. I put the value I actually want —
`sql` — in the 9th slot.

**Why `sql FROM sqlite_schema`?** SQLite keeps a built-in system table called
`sqlite_schema` (also known as `sqlite_master`). Its `sql` column stores the full
`CREATE TABLE …` statement for **every** table in the database. Selecting it
dumps the entire schema into the response, which solves the challenge.

**Why `'))` and `--`?** `'))` closes the string and the two parentheses from
Step 1 so my `UNION` is valid SQL; `--` comments out the rest of the original
query so it doesn't cause a syntax error.

## Why it works

The search builds its SQL by pasting `q` straight into the query string, so a
single quote lets me escape the string and add my own `UNION SELECT`. Because the
error message also leaked the query and the DB type, I didn't even have to guess
the structure.

## What I learned

- A single `'` is the fastest SQLi probe, and a verbose error can hand you the
  whole query.
- UNION injection needs the **exact column count** of the original query; number
  placeholders find it and map the output positions.
- `sqlite_schema` / `sqlite_master` holds every table's `CREATE` statement — the
  go-to target for dumping a SQLite schema.

## Remediation

**Vulnerability:** UNION-based SQL injection in product search, plus verbose DB
errors. OWASP Top 10 **A03:2021 – Injection**.

How a developer should fix it:

1. **Use parameterised queries**, so `q` is always data and can never add SQL.
2. **Never return raw database errors** to the client; log them server-side and
   send a generic message, so the query and DB type aren't leaked.
3. **Least privilege:** the app's DB user shouldn't be able to read system
   tables like `sqlite_schema` if it doesn't need to.
