# CAPTCHA Bypass

- **Difficulty:** ⭐⭐⭐
- **Category:** Broken Anti Automation
- **Date solved:** 2026-12-03

## The goal

Submit **10 or more customer feedbacks within 20 seconds** — fast enough that no
human filling in a form (and solving a CAPTCHA each time) could do it.

## Background

The feedback form has a **CAPTCHA**: a little maths question you answer to prove
you're human. When you submit, the request body carries two extra fields:

```json
{ "captchaId": 0, "captcha": "3", "comment": "...", "rating": "2", "UserId": 14 }
```

- `captchaId` — which CAPTCHA question the server asked.
- `captcha` — my answer to it.

A CAPTCHA is supposed to be **one-time**: solve it, submit once, and it's spent.
The bug here is that Juice Shop checks the answer but **never invalidates the
CAPTCHA after use**. So the same `captchaId` + answer keeps being accepted, which
means I can **replay** the same solved request as many times as I like. That
defeats the whole anti-automation control.

## What I did

### Step 1: Capture one solved feedback

I submitted a single feedback normally and intercepted it in Burp. The body had a
`captchaId` of `0` and the correct answer `captcha: "3"`, and the server replied
**201 Created** — the feedback was accepted:

![A single feedback POST with captchaId 0, captcha 3, returning 201 Created](../screenshots/08-captcha-bypass/single-request.png)

The key realisation: I can resend this exact request and the CAPTCHA answer is
**still accepted**, because it isn't consumed on first use.

### Step 2: Send it to Intruder and mark a payload position

I sent the request to Burp **Intruder** and put a payload marker in the `comment`
field, so each copy is slightly different but everything else — crucially the
solved `captchaId`/`captcha` — stays the same:

![Burp Intruder with a payload marker inside the comment field](../screenshots/08-captcha-bypass/payload-position.png)

### Step 3: Configure a numeric payload (0–10)

I set the payload type to **Numbers**, **Sequential**, from **0 to 10**, step
**1** — that's 11 feedbacks, comfortably over the required 10:

![Intruder payload set to numeric sequential 0 to 10](../screenshots/08-captcha-bypass/payload-config.png)

### Step 4: Fire the attack

I started the attack. Every request came back **201 Created**, and Intruder sent
them all in a couple of seconds — far inside the 20-second window:

![Intruder results: all requests returning 201 Created](../screenshots/08-captcha-bypass/intruder-results.png)

That submitted 10+ feedbacks in well under 20 seconds, which solved the challenge.

## Why it works

The CAPTCHA is validated but **not invalidated**. Once I've solved it once, the
`captchaId`/answer pair stays valid, so I can replay the solved request in a loop.
With no one-time-use enforcement and **no rate limiting** on the endpoint, a tool
like Intruder submits dozens of feedbacks in seconds — exactly the automation the
CAPTCHA was meant to stop.

## What I learned

- A CAPTCHA only works if it's **single-use**: solve → spend → require a new one.
  Reusable answers make it decorative.
- **Rate limiting** is a separate, necessary control — even a perfect CAPTCHA
  needs it as a backstop against replay.
- Burp **Intruder** turns one captured request into a flood; a payload marker in a
  harmless field (the comment) is enough to iterate.

## Remediation

**Vulnerability:** the anti-automation CAPTCHA can be replayed, and the endpoint
has no rate limiting. OWASP Top 10 **A04:2021 – Insecure Design** (insufficient
anti-automation).

How a developer should fix it:

1. **Make each CAPTCHA one-time-use:** mark it solved/consumed the first time it's
   accepted and reject any reuse of that `captchaId`.
2. **Add server-side rate limiting** on the feedback endpoint (per user / IP), so
   a burst of submissions is throttled regardless of the CAPTCHA.
3. **Expire CAPTCHAs quickly** and bind each answer to a single submission.
