# GDPR Data Erasure

- **Difficulty:** ⭐⭐⭐
- **Category:** Broken Authentication
- **Date solved:** 2026-12-02

## The goal

Log in as **Chris' "erased" account** — an account that was deleted through the
GDPR data-erasure request, so it shouldn't be usable anymore.

## Background

Under GDPR, a user can ask for their data to be erased. The catch is **how**
Juice Shop "erases" it: instead of really deleting the row, it does a
**soft delete** — it just sets a `deletedAt` timestamp on the account and leaves
everything else in the database. The account is still there; the app simply
hides it.

Login normally filters those out. The query looks roughly like:

```sql
SELECT * FROM Users
WHERE email = '<email>' AND password = '<hash>' AND deletedAt IS NULL
```

That last `deletedAt IS NULL` is the whole "erasure." It's the same SQL
injection point as the other login challenges ([Login Jim](02-login-jim.md),
[Login Bender](03-login-bender.md)) — but this time I use the injection to defeat
the `deletedAt` filter and log in as a deleted user.

## What I did

### Step 1: Find a deleted account

I didn't know Chris's exact email yet, so I used the injection to ask the
database directly: *"log me in as any account that has been deleted."* In the
login request I set the email to:

```
test' or deletedAt IS NOT NULL--
```

- `test'` closes the email string (and matches nothing real).
- `or deletedAt IS NOT NULL` flips the normal filter around: instead of
  *not deleted*, I ask for accounts that **have** a `deletedAt` set — i.e. the
  erased ones.
- `--` comments out the rest of the query (the password and the original
  `deletedAt IS NULL` check), so my password doesn't matter.

The server returned **200 OK** and logged me in. The response's `umail` field
revealed whose erased account I'd landed on: **chris.pike@juice-sh.op**.

![Login with 'or deletedAt IS NOT NULL--' returning chris.pike@juice-sh.op](../screenshots/07-gdpr-data-erasure/discovery-deleted-user.png)

### Step 2: Log in as Chris directly

Now that I knew the email, I logged in straight as Chris by commenting out the
password and the `deletedAt IS NULL` check:

```
chris.pike@juice-sh.op' --
```

- `chris.pike@juice-sh.op'` matches his row and closes the string.
- `--` comments out `AND password = '…' AND deletedAt IS NULL`, so the query
  returns Chris's account even though it's marked deleted and I don't know his
  password.

**200 OK**, and the response is Chris's session (`umail: chris.pike@juice-sh.op`).
The challenge was solved.

![Login with chris.pike@juice-sh.op' -- returning his session](../screenshots/07-gdpr-data-erasure/login-as-chris.png)

> **Other way to find his email:** I could also have opened the Juice Shop Docker
> container and pulled the SQLite database file
> (`juice-shop/data/juiceshop.sqlite`), then read the `Users` table to find
> Chris's address. The injection in Step 1 was faster and didn't need the DB
> file.

## Why it works

Two separate problems stack up:

1. **Soft delete isn't erasure.** The "erased" account is still fully present in
   the database, protected only by a `deletedAt IS NULL` filter in the query.
2. **SQL injection in login.** Because the email is pasted straight into the SQL,
   I can comment out that filter (`--`) and log in as a deleted account without
   its password. GDPR erasure that leaves the row behind is no erasure at all
   once the filter can be bypassed.

## What I learned

- A "soft delete" (`deletedAt` flag) is not real deletion — the data survives and
  can be reached if any query forgets or can be tricked past the filter.
- The same login SQLi gives different wins depending on **what you comment out**:
  here, bypassing the `deletedAt` check instead of a password.
- `IS NOT NULL` is a handy trick to *invert* a filter and enumerate exactly the
  rows an app is trying to hide.

## Remediation

**Vulnerability:** SQL injection in login, plus GDPR "erasure" implemented as a
soft delete. OWASP Top 10 **A03:2021 – Injection** (and a privacy/data-handling
failure).

How a developer should fix it:

1. **Use parameterised queries** so the email can never change the SQL — this
   alone stops the bypass.
2. **Actually erase on a GDPR request:** hard-delete or irreversibly anonymise
   the row, don't just set a flag.
3. **Don't rely on a single `WHERE` filter** to enforce whether an account can
   log in; deleted/disabled accounts shouldn't be loadable by the auth path at
   all.
