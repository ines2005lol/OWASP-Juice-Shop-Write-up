# Zero Stars

- **Difficulty:** ⭐
- **Category:** Improper Input Validation
- **Date solved:** 2026-11-26

## The goal

Give a devastating zero-star feedback to the store.

## Background

The **Customer Feedback** page has a comment box, a star slider (1 to 5) and a
CAPTCHA. The **Submit** button stays disabled until you pick at least one
star, so the interface never lets you send a rating of 0.

But that check only lives in the browser. When you click Submit, the frontend
sends a JSON request to `POST /api/Feedbacks/`, and the server stores whatever
`rating` it receives.

## What I did

### Step 1: Send a normal feedback through Burp Suite

I turned on **Intercept** in Burp Suite's Proxy tab, then filled in the
feedback form normally: a comment, 1 star, and the answer to the CAPTCHA. When
I clicked **Submit**, Burp caught the request before it reached the server.

### Step 2: Change the rating to 0

The request body looked like this:

```json
{
    "captchaId": 15,
    "captcha": "-9",
    "comment": "eww (anonymous)",
    "rating": 1
}
```

I changed `"rating": 1` to `"rating": 0` and clicked **Forward**:

![Intercepted POST /api/Feedbacks/ request in Burp with rating set to 0](../screenshots/13-zero-stars/burp-request.png)

The server accepted the feedback with a rating of 0, which solved the
challenge.

## Why it works

The "at least one star" rule is only enforced by the frontend (a disabled
button). The API itself doesn't check that `rating` is between 1 and 5. Anyone
who can edit the request, with a proxy like Burp, DevTools, or a plain `curl`
command, can skip the interface and send any value they want.

The CAPTCHA didn't help either: it proves a human filled in the form, but it
doesn't protect the *other* fields in the request from being changed.

## What I learned

- Client-side validation is for user convenience, not security. The server
  must never trust it.
- Intercepting a request with Burp Suite and editing it before forwarding is a
  quick way to test what the server really accepts.
- Disabled buttons and limited sliders are a hint: try sending the values the
  interface won't let you choose.

## Remediation

**Vulnerability:** missing server-side input validation. Related to OWASP Top
10 **A04: Insecure Design** (trusting the client) and the **Improper Input
Validation** weakness (CWE-20).

How a developer should fix it:

1. **Validate on the server.** Reject any feedback whose `rating` isn't an
   integer from 1 to 5, and return a `400 Bad Request`.
2. **Enforce it in the data model too**, for example with a database
   constraint or ORM validation (`min: 1, max: 5`), so no code path can store
   an invalid rating.
3. **Keep client-side validation** for a good user experience, but treat it
   as a convenience only.
4. **Validate every field the same way**, not just the one the UI restricts:
   types, lengths and allowed values.
