# Login Admin

- **Difficulty:** ⭐⭐
- **Category:** Injection (SQL Injection)
- **Date solved:** 2026-11-28

## The goal

Log in with the administrator's user account, without knowing the password.

## Background

When you log in, the frontend sends `POST /rest/user/login` with your email and
password as JSON. On the server, Juice Shop builds the SQL query by pasting the
email straight into the query string:

```sql
SELECT * FROM Users WHERE email = '<email>' AND password = '<hash>' AND deletedAt IS NULL
```

Because the email goes in unescaped, anything I type in the email field becomes
part of the query. That's a **SQL injection**.

## What I did

### Step 1: Find the admin's email

The **About Us** page shows a customer feedback carousel. One of the feedbacks
is signed with the admin's email address, partly masked:

> I love this shop! Best products in town! Highly recommended! (\*\*\*in@juice-sh.op)

![Admin feedback on the About page revealing an @juice-sh.op email](../screenshots/14-login-admin/feedback-admin-email.png)

From the `***in@juice-sh.op` hint, the full address is **admin@juice-sh.op**.

### Step 2: Confirm the field is injectable

I intercepted the login request in Burp Suite and put a single quote `'` in the
email: `"email": "test'"`. The server answered with a **500** and a full SQL
error, which leaked the query it was building:

```
SELECT * FROM Users WHERE email = 'test'' AND password = '...' AND deletedAt IS NULL
```

![500 SQLITE_ERROR response leaking the SQL query](../screenshots/14-login-admin/sqli-error.png)

The extra quote broke the query (`SQLITE_ERROR: unrecognized token`), which
proves my input lands inside the SQL unescaped.

### Step 3: Inject to bypass the password check

I set the email to the admin's address followed by an injection that makes the
`WHERE` always true, and commented out the rest is not even needed here:

```json
{
    "email": "admin@juice-sh.op' OR '1'='1",
    "password": "12345678"
}
```

The query the server runs becomes:

```sql
SELECT * FROM Users WHERE email = 'admin@juice-sh.op' OR '1'='1' AND password = '...' AND deletedAt IS NULL
```

The server returned **200 OK** with an authentication **token** for
`admin@juice-sh.op`, which logged me in as the administrator and solved the
challenge.

![200 OK login response with an admin authentication token](../screenshots/14-login-admin/login-success.png)

## Why it works

The email is concatenated into the SQL query instead of being passed as a
parameter. My `'` closes the email string early, and `OR '1'='1` adds a
condition that is always true. The database returns the first matching row,
which is the admin, and the app hands back that user's session token. The
password I typed never mattered.

## What I learned

- A single quote is the fastest way to test a field for SQL injection: if it
  triggers a SQL error, the input isn't being escaped.
- Verbose error messages are a gift to an attacker. The 500 response printed
  the exact query, which made the injection trivial to craft.
- Public pages (About, feedback) can leak the identifiers an attacker needs,
  like the admin's email.

## Remediation

**Vulnerability:** SQL injection. OWASP Top 10 **A03: Injection**.

How a developer should fix it:

1. **Use parameterised queries / prepared statements.** Pass the email as a
   bound parameter so the database treats it as data, never as SQL. With the
   Sequelize ORM, use `where: { email }` instead of a raw query string.
2. **Never build SQL by string concatenation** with user input.
3. **Hide internal errors.** Return a generic "invalid credentials" message and
   log the real error server-side, so the query is never leaked.
4. **Apply least privilege** to the database account, and validate input, as
   defence in depth.
