# Login Jim

- **Difficulty:** ⭐⭐⭐
- **Category:** Injection
- **Date solved:** 2026-12-02

## The goal

Log in with **Jim's** user account, without knowing his password.

## Background

**SQL injection** happens when user input is pasted straight into a database
query instead of being kept separate from it. The login form sends an email and
password, and the server likely builds a query like:

```sql
SELECT * FROM Users
WHERE email = '<email>' AND password = '<hashed password>' AND deletedAt IS NULL
```

If the email isn't sanitised, I can put SQL **syntax** inside it and change what
the query means.

## What I did

### Step 1: Inject into the email field

I sent a login request (captured in Burp) with Jim's email plus an SQL fragment
in the **email** field, and any password:

```json
{
  "email": "jim@juice-sh.op' OR '1'='1",
  "password": "11111111"
}
```

![Burp request with the SQLi email, and the response returning Jim's token](../screenshots/02-login-jim/sqli-login.png)

### Step 2: Why this logs in as Jim specifically

Dropping my input into the query gives roughly:

```sql
WHERE email = 'jim@juice-sh.op' OR '1'='1' AND password = '...' AND deletedAt IS NULL
```

In SQL, **`AND` binds tighter than `OR`**, so this reads as:

```sql
WHERE email = 'jim@juice-sh.op'
   OR ('1'='1' AND password = '...' AND deletedAt IS NULL)
```

My password is wrong, so the second half (the part in brackets) is **false**.
That leaves just `email = 'jim@juice-sh.op'`, so the query returns **Jim's row**.
The app logs in as the first row it gets back, which is Jim.

The `'` after his email is the key: it closes the email string early so
everything after it is read as SQL, not as text.

### Step 3: Confirm it worked

The response came back `200 OK` with an authentication token, and the decoded
details show Jim's account:

```
"umail": "jim@juice-sh.op",
"bid": 2
```

The challenge was solved.

## Why it works

The login endpoint builds its SQL query by **concatenating** the email straight
into the string. A single quote in my input breaks out of the string and lets me
add my own SQL logic. The server trusts the input as code instead of treating it
as plain data.

## What I learned

- A single `'` in an input is the quickest test for SQL injection: if the app
  breaks or behaves oddly, the input is reaching the query unescaped.
- SQL operator precedence matters: `AND` before `OR` is what makes this payload
  target Jim instead of just logging in as any user.
- Injection lets you rewrite the *logic* of a query, not just read extra data.

## Remediation

**Vulnerability:** SQL injection in the login query. OWASP Top 10
**A03:2021 – Injection**.

How a developer should fix it:

1. **Use parameterised queries / prepared statements.** The email and password
   are sent as separate parameters, so the database treats them as data and
   never as SQL. This is the real fix.
2. **Use an ORM safely**, letting it bind parameters rather than building query
   strings by hand.
3. **Validate input** (e.g. a proper email format) as an extra layer, though it
   never replaces parameterisation.
4. **Don't leak which part failed**, and always hash passwords, so a returned
   row still can't be trivially abused.
