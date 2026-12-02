# Forged Review

- **Difficulty:** ⭐⭐⭐
- **Category:** Broken Access Control
- **Date solved:** 2026-12-02

## The goal

Post a product review **as another user** (or edit any user's existing review).

## Background

Same idea as [Forged Feedback](01-forged-feedback.md): the review request
carries an **`author` field** in its body. If the server trusts that field
instead of taking the author from the logged-in session, I can set it to any
email and the review is attributed to that person. That's broken access control
(an IDOR on the author).

## What I did

### Step 1: Capture the review request

I submitted a review on a product while intercepting the request in Burp. The
body contained the review text and an **`author`** field.

### Step 2: Change the author's email

I edited the `author` value to a **different user's email** and forwarded the
request. The server accepted it and saved the review under that email:

```json
{
  "message": "love it",
  "author": "e@gmail.com"
}
```

![Response showing the review saved under a different author email](../screenshots/06-forged-review/forged-review-response.png)

The challenge was solved.

## Why it works

The review endpoint takes the `author` straight from the request body and saves
it as-is. It never checks that `author` matches the account that's actually
logged in, so whoever sends the request decides whose name goes on the review.

## What I learned

- An `author`/`email`/`UserId` field in a request body is a red flag: if the
  server trusts it, you can impersonate anyone.
- The same broken-access-control pattern shows up across different features
  (feedback, reviews), because they share the same root cause.
- Identity must come from the session, never from a value the client can edit.

## Remediation

**Vulnerability:** the review's author is taken from a client-supplied field
instead of the session. OWASP Top 10 **A01:2021 – Broken Access Control** (IDOR).

How a developer should fix it:

1. **Set the author from the authenticated session** on the server, and ignore
   any `author` sent in the body.
2. **Check ownership on edits**, so a user can only change their own review.
3. **Never trust client-supplied identity fields** for who performed an action.
