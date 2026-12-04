# Reset Jim's Password

- **Difficulty:** ⭐⭐⭐
- **Category:** Broken Authentication
- **Date solved:** 2026-12-04

## The goal

Reset **Jim's** password through the
[Forgot Password](http://localhost:3001/#/forgot-password) flow, using the
**original answer** to his security question.

## Background

Like the other password-reset challenges, this isn't about brute force — the
reset flow asks a **security question**, and the whole difficulty is working out
the real answer. Jim's security question is:

> *Your eldest siblings middle name?*

So I needed two things: to figure out **who Jim actually is**, and then the
**middle name of his oldest sibling**.

## What I did

### Step 1: Find something about Jim

I started with his email, `jim@juice-sh.op`, and went looking for anything he'd
left in the app — the **photo wall** had nothing useful, so I worked through the
**customer reviews** on the products one by one. On one product I found a review
posted by Jim:

> **jim@juice-sh.op** — *"Looks spacy on Bones' new tricorder!"*

### Step 2: Recognise the reference

"**Bones**" and "**tricorder**" are **Star Trek** references — Dr. "Bones" McCoy
and the tricorder gadget. That strongly implies Jim is a Star Trek character.
The obvious "Jim" in Star Trek is **James T. Kirk** (everyone calls him Jim).

### Step 3: Find the oldest sibling's middle name

I searched for Jim / James T. Kirk's family. Kirk has an **older brother**:
**George Samuel Kirk** (who actually goes by "Sam"). His **middle name is
Samuel**.

So the answer to "your eldest sibling's middle name" is **Samuel**.

### Step 4: Reset the password

I opened `/#/forgot-password`, entered **`jim@juice-sh.op`**, and when the
security question appeared I answered **Samuel**. That let me set a new password,
which solved the challenge.

## Why it works

Security questions are **weak authentication**: the "secret" is a fact about a
person, and if you can identify the person you can usually look the answer up.
Here the answer is a piece of **fictional-character trivia** that's freely
searchable once you spot the Star Trek clue hidden in a product review. A reset
mechanism that can be completed with public/guessable trivia is no real barrier.

## What I learned

- **User-generated content is recon gold.** Reviews, photo captions, and
  profiles can leak identity clues — here a throwaway review tied Jim to a whole
  fictional backstory.
- Juice Shop's users are **themed** (Star Trek, etc.); recognising the theme
  often hands you the answer.
- Security-question answers are **OSINT**, not secrets — same lesson as
  [Bjoern's Favorite Pet](14-bjoerns-favorite-pet.md).

## Remediation

**Vulnerability:** password reset gated by a **guessable security question**.
OWASP Top 10 **A07:2021 – Identification and Authentication Failures**.

How a developer should fix it:

1. **Don't use security questions for resets.** Prefer a time-limited reset link
   sent to a verified email, plus MFA.
2. **If questions must exist, let users write their own** and warn against
   publicly-knowable answers.
3. **Rate-limit and alert** on reset attempts so answers can't be guessed freely.
4. **Store answers hashed**, treated like passwords.
