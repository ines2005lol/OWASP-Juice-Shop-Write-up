# Visual Geo Stalking

- **Difficulty:** ⭐⭐
- **Category:** Sensitive Data Exposure
- **Date solved:** 2026-11-29

## The goal

Work out the answer to **Emma's security question** by looking at a photo she
uploaded to the **Photo Wall**, then use that answer to reset her password
through the **Forgot Password** page.

## Background

This is the sibling of the **Meta Geo Stalking** challenge (John). Same idea,
but a different twist: last time the location was hidden in the photo's EXIF
**metadata**. Here the clue is right there **in the picture itself** — you just
have to look closely.

Emma's security question is *"Company you first worked for as an adult?"*, so a
photo of her old workplace is enough to answer it.

## What I did

### Step 1: Find Emma's photo on the Photo Wall

On the **Photo Wall** there's a photo of a building captioned
*"My old workplace... (© E=ma²)"*. The `E=ma²` signature is a play on
**E = mc²** and points to **Emma**.

![Photo Wall picture of a building captioned "My old workplace... (© E=ma²)"](../screenshots/24-visual-geo-stalking/photo-wall-old-workplace.png)

### Step 2: Confirm Emma's email

I checked the **administration** page's Registered Users list and found Emma's
account: **`emma@juice-sh.op`**.

![Admin Registered Users list with emma@juice-sh.op](../screenshots/24-visual-geo-stalking/admin-users-emma.png)

### Step 3: Read the company name off the photo

The security question asks for the **company Emma first worked for**, and the
caption says this building is her *old workplace*. So the answer is the name of
the company in that building. Zooming into one of the windows, there's a logo on
the glass that reads **ITSec**.

![Zoom on a window showing the "ITSec" logo on the glass](../screenshots/24-visual-geo-stalking/window-itsec-logo.png)

### Step 4: Reset Emma's password

I went to the **Forgot Password** page (`/#/forgot-password`), entered
`emma@juice-sh.op`, and her security question appeared ("Company you first
worked for as an adult?"). I answered:

```
ITSec
```

The answer was accepted, so I set a new password and took over her account,
which solved the challenge.

## Why it works

Two things combine, just like in Meta Geo Stalking:

1. **The photo leaks personal information.** Emma posted a picture of her old
   workplace, and the company's name is literally readable on the building.
   Something she thought was an innocent photo exposes the answer to her secret
   question.
2. **The security question is weak.** "Company you first worked for" is the kind
   of fact that's easy to find — on LinkedIn, in a CV, or, here, in a photo the
   person posted themselves.

Together they let an attacker reset someone's password without knowing the old
one, purely from public information.

## What I learned

- Metadata isn't the only thing photos leak — the **visible content** (signs,
  logos, landmarks, reflections) can reveal just as much. Always look at the
  pixels, not just the EXIF.
- Security questions based on biography (first job, first school, mother's maiden
  name) are weak, because the answers are discoverable through OSINT.
- The `E=ma²` signature is a nice reminder that usernames/handles are clues too:
  they often map back to a real identity.

## Remediation

**Vulnerability:** personal information exposed through a user upload, feeding a
weak security-question password reset. OWASP Top 10 **A07: Identification and
Authentication Failures** (and related to Sensitive Data Exposure).

How a developer should fix it:

1. **Drop security questions** in favour of stronger recovery (email/SMS reset
   links, MFA).
2. **If security questions are kept**, don't use biographical facts whose answers
   are public or guessable, and treat the answer like a password (hashed,
   rate-limited).
3. **Rate-limit the reset flow** so answers can't be brute-forced.
4. **Remind users** that photos they share can expose personal details — not
   just through metadata, but through what's actually in frame.
