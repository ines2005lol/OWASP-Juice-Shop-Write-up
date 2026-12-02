# Admin Registration

- **Difficulty:** ⭐⭐⭐
- **Category:** Improper Input Validation
- **Date solved:** 2026-12-02

## The goal

Register a new user that has **administrator** privileges.

## Background

This is a **mass assignment** bug. When a form sends an object to the server
(here: email, password, security question…), the server may blindly save
*every* field it receives into the database. If the user object has a `role`
field, and the server doesn't restrict which fields can be set at registration,
then I can send a `role` I was never meant to control.

The registration form never shows a "role" option, but that doesn't matter: I
can add the field to the request myself.

## What I did

### Step 1: Register normally and read the response

I registered a normal account and looked at the response. The server echoed back
the created user, including a field I hadn't sent:

```json
"role": "customer"
```

![Normal registration response showing role: customer](../screenshots/04-admin-registration/normal-registration.png)

That told me the account has a `role`, and that `customer` is the default. The
obvious question: what if I send `role` myself and set it to `admin`?

### Step 2: Add `role: admin` to the request

I captured a registration request in Burp and added a `role` field set to
`admin`:

```json
{
  "email": "admin.2@juice-sh.op",
  "password": "ines2005",
  "passwordRepeat": "ines2005",
  "securityQuestion": { "id": 1, "question": "Your eldest siblings middle name?" },
  "securityAnswer": "meow",
  "role": "admin"
}
```

![Registration request with role: admin added](../screenshots/04-admin-registration/request-role-admin.png)

### Step 3: Confirm the admin account was created

The server created the account **with the role I sent**:

```json
"id": 28,
"email": "admin.2@juice-sh.op",
"role": "admin",
"profileImage": "/assets/public/images/uploads/defaultAdmin.png"
```

The `role` is `admin` and it even got the default **admin** profile image. The
challenge was solved.

## Why it works

The registration endpoint takes the whole request body and saves it to the new
user, including fields the UI never offers. It trusts the client to only send
"safe" fields, but the client controls the whole request, so I can add `role`
and the server stores it unchecked.

## What I learned

- Response bodies are a great source of clues: seeing `role: customer` revealed a
  field I could try to control.
- **Mass assignment:** if the server saves every field it receives, I can set
  fields the form never exposes.
- The form hiding a field is not the same as the server rejecting it.

## Remediation

**Vulnerability:** mass assignment lets a user set their own `role` at
registration. OWASP Top 10 **A08:2021 – Software and Data Integrity Failures**
(and improper input validation).

How a developer should fix it:

1. **Allowlist the fields** that can be set at registration (email, password,
   security question/answer) and ignore everything else in the body.
2. **Never let the client set privilege fields** like `role`. Set `role` to
   `customer` on the server, always.
3. **Separate the input model from the database model**, so request fields can't
   map directly onto sensitive columns.
4. **Enforce authorization server-side**, so even a tampered `role` wouldn't
   grant admin access without a proper check.
