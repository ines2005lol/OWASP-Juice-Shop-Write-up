# Empty User Registration

- **Difficulty:** ⭐⭐
- **Category:** Improper Input Validation
- **Date solved:** 2026-11-29

## The goal

Register a user with an **empty email and password**.

## Background

The registration form in the browser won't let you submit with empty fields:
the inputs are required, so you can't even click the button. But the form just
sends a `POST /api/Users/` request with a JSON body. If I build that request
myself in Burp, I can send whatever I want and see what the *server* really
accepts.

## What I did

### Step 1: Capture the registration request

I registered normally once with Intercept on, then sent the
`POST /api/Users/` request to **Repeater** so I could edit and resend it.

### Step 2: First attempt — empty strings (failed)

My first idea was to set the fields to empty strings:

```json
{
    "email": "",
    "password": "",
    "passwordRepeat": "",
    "securityQuestion": { "id": 1, "question": "Your eldest siblings middle name?", ... },
    "securityAnswer": "x"
}
```

![Request body with email, password and passwordRepeat set to empty strings](../screenshots/07-empty-user-registration/empty-strings-body.png)

The server rejected it with **400 Bad Request**:

```
Invalid email/password cannot be empty
```

![400 Bad Request response: Invalid email/password cannot be empty](../screenshots/07-empty-user-registration/400-cannot-be-empty.png)

So there *is* a check, but it only catches empty **strings** (`""`).

### Step 3: Second attempt — remove the fields entirely (worked)

Instead of sending empty strings, I **deleted the `email`, `password` and
`passwordRepeat` keys** from the JSON altogether, leaving only the security
question and answer:

```json
{
    "securityQuestion": { "id": 1, "question": "Your eldest siblings middle name?", ... },
    "securityAnswer": "x"
}
```

![Working request body with the email and password fields removed](../screenshots/07-empty-user-registration/working-body-fields-removed.png)

This time the server answered **201 Created** and made the account, with
`email: null`:

```json
{
    "status": "success",
    "data": { "id": 26, "role": "customer", "email": null, "deletedAt": null, ... }
}
```

![201 Created response showing a new user with email null](../screenshots/07-empty-user-registration/201-created.png)

A user with no email and no password was registered, which solved the challenge.

## Why it works

The validation checks whether email/password are **empty strings**, but it
doesn't check whether the fields are **present at all**. When I remove the keys,
the value is `undefined`/`null`, which slips past the "cannot be empty" check.
The database column allows `null`, so the record is created with no credentials.

In short: the check handles one shape of bad input (`""`) but not the other
(missing/`null`). That inconsistency is the bug.

## What I learned

- Required fields in a form are a UI convenience; the API is what you must test.
- "Not empty" and "present and valid" are different checks. Validating only
  `""` leaves `null`/missing values wide open.
- Repeater is ideal for this: tweak one thing (empty string → removed field) and
  resend to compare responses.

## Remediation

**Vulnerability:** incomplete input validation on registration. OWASP Top 10
**A04: Insecure Design** / related to **Improper Input Validation (CWE-20)**.

How a developer should fix it:

1. **Require the fields explicitly.** Reject the request if email or password
   is missing, `null`, or empty, all in the same check.
2. **Validate format and strength**: a well-formed email and a password that
   meets the policy, not just "non-empty".
3. **Enforce it at the database layer too** (`allowNull: false`, unique email),
   so no code path can create a credential-less account.
4. **Use a schema validator** (e.g. JSON schema / a validation library) so every
   field's presence, type and format is checked consistently.
