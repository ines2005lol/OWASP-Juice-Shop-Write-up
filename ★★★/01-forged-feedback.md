# Forged Feedback

- **Difficulty:** ⭐⭐⭐
- **Category:** Broken Access Control
- **Date solved:** 2026-12-02

## The goal

Post some feedback in **another user's name**.

## Background

The feedback form on the Contact page lets a logged-in user leave a comment and
a rating. The form shows *your* customer field as read-only, so in the browser
you can only post as yourself.

But "who is this feedback from" is sent to the server as a **`UserId` field in
the request body**. If the server trusts whatever `UserId` the browser sends,
instead of deciding it from the logged-in session, then anyone can post as any
user just by changing that number. That's an **Insecure Direct Object Reference
(IDOR)**, a kind of broken access control.

## What I did

### Step 1: Capture the feedback request

I filled in the feedback form and submitted it while intercepting the request.
The body the browser sent included my own user id:

```json
{
  "UserId": 1,
  "captchaId": 3,
  "captcha": "37",
  "comment": "hello (**in@juice-sh.op)",
  "rating": "3"
}
```

![Original feedback request with UserId 1](../screenshots/01-forged-feedback/request-original.png)

### Step 2: Change the UserId

I edited the request body and changed **`UserId` from `1` to `5`**, so the
feedback would be attributed to a different user, then let it through.

### Step 3: Confirm it posted as another user

The server accepted it and saved the feedback under **`UserId: 5`**, not my own
account:

```json
{
  "status": "success",
  "data": {
    "id": 14,
    "UserId": 5,
    "comment": "hello (**in@juice-sh.op)",
    "rating": 3
  }
}
```

The challenge was solved.

![Response showing the feedback saved under UserId 5](../screenshots/01-forged-feedback/response-forged.png)

## Why it works

The server takes the `UserId` straight from the request body and trusts it. It
never checks that the `UserId` matches the account that's actually logged in. So
the read-only customer field in the browser is the only thing stopping you from
forging the author, and the browser is fully under the user's control.

## What I learned

- The frontend showing a field as read-only means nothing: the real value is in
  the request, and the request can be edited.
- `UserId`/`id` fields in a request body are a classic IDOR target. Always try
  changing them to someone else's.
- Access control has to be decided by the server from the session, never from
  values the client sends.

## Remediation

**Vulnerability:** the author of the feedback is taken from a client-supplied
`UserId` instead of the session. OWASP Top 10 **A01:2021 – Broken Access
Control** (IDOR).

How a developer should fix it:

1. **Derive the user from the session, not the request.** Set the feedback's
   `UserId` from the authenticated token on the server, and ignore any `UserId`
   sent in the body.
2. **Never trust client-supplied identifiers** for ownership or authorization.
3. **Check authorization on every write**, confirming the logged-in user is
   allowed to act as the identity the action affects.
