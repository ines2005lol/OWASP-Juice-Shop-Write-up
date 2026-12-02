# Bjoern's Favorite Pet

- **Difficulty:** ⭐⭐⭐⭐
- **Category:** Broken Authentication
- **Date solved:** 2026-12-02

## The goal

Reset the password of **Bjoern's OWASP account** through the
[Forgot Password](http://localhost:3001/#/forgot-password) flow, using the
**real answer** to his security question (his favorite pet's name).

## Background

The "forgot password" flow asks a **security question** instead of a password.
Security questions are weak because the answers are often **public facts** you
can find online. This challenge is pure **OSINT** (Open-Source INTelligence):
the account belongs to Björn Kimminich, the real creator of OWASP Juice Shop,
and the answer to "favorite pet" is sitting in his public social media.

Bjoern has two accounts in the app (a personal one and an **OWASP** one). This
challenge targets the **OWASP** account, whose security question is about his
favorite pet.

## What I did

### Step 1: Find his online profiles

I searched his name and found his **GitHub profile**, which links out to all of
his social accounts (Facebook, Instagram, LinkedIn, Twitter, etc.):

![Björn Kimminich's profile page linking to all his social accounts](../screenshots/01-bjoerns-favorite-pet/profile-links.png)

### Step 2: Work through the accounts

I went through them one by one:

- **Facebook** — nothing useful about a pet.
- **Instagram** (`bkimminich`) — this is where I found it.

### Step 3: Find the pet's name in the comments

On one of his Instagram posts (a cat photo), the **comments** give the pet's
name. Someone wrote *"she looks like a Zaya to me"*, and the thread treats
**Zaya** as the cat's name:

![Instagram comments naming the cat "Zaya"](../screenshots/01-bjoerns-favorite-pet/instagram-zaya-comment.webp)

So the answer to the security question is **Zaya**.

### Step 4: Reset the password

I opened `/#/forgot-password`, entered Bjoern's OWASP email, and when the
security question appeared I answered **Zaya**. That let me set a new password,
which solved the challenge.

## Why it works

The security question's answer is a **public fact** that anyone can dig up from
his social media. A "secret" that's posted online isn't a secret, so the
password-reset flow can be completed by a stranger doing a bit of research.

## What I learned

- Security questions are a weak form of authentication: the answers are often
  discoverable through OSINT.
- A single profile (here GitHub) often links to every other account, making it
  the natural starting point for recon.
- Clues hide in **comments**, not just posts, so read the whole thread.

## Remediation

**Vulnerability:** password reset protected by a guessable, publicly-known
security answer. OWASP Top 10 **A07:2021 – Identification and Authentication
Failures**.

How a developer should fix it:

1. **Don't use security questions as a reset mechanism.** Prefer a
   time-limited reset link sent to a verified email, or multi-factor auth.
2. **If questions must exist, let users write their own** and warn them not to
   use publicly-known facts.
3. **Rate-limit and alert** on reset attempts, so guessing answers isn't free.
4. **Treat answers like passwords:** store them hashed, never in plain text.
