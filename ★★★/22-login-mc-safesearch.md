# Login MC SafeSearch

- **Difficulty:** ⭐⭐⭐
- **Category:** Sensitive Data Exposure
- **Date solved:** 2026-11-29

## The goal

Log in with **MC SafeSearch's original credentials**, without SQL injection or
any other bypass. In other words: find out his real password the way an attacker
would, through **OSINT** (open-source intelligence, i.e. digging up public
information).

## What I did

### Step 1: Find MC SafeSearch's email

I opened the **administration** page (`/#/administration`) and looked at the
**Registered Users** list. One of the accounts is
**`mc.safesearch@juice-sh.op`**.

![Registered Users list in the admin panel with mc.safesearch highlighted](../screenshots/22-login-mc-safesearch/admin-users-list.png)

So I had the email. Now I needed his *original* password, not a reset or a
bypass.

### Step 2: OSINT — search for "MC SafeSearch"

The name "MC SafeSearch" is a strong hint that this is an OSINT challenge, so I
searched for it on Google. The first result was a **YouTube music video** ("MC
SafeSearch – Protect Ya' Passwordz", a rap about password hygiene). I watched it
for clues.

![YouTube video showing a reset-password screen](../screenshots/22-login-mc-safesearch/youtube-video.png)

### Step 3: First guess from the video (failed)

In the video, a reset-password screen shows **`N3wPassword`**, so I tried:

- **Email:** `mc.safesearch@juice-sh.op`
- **Password:** `N3wPassword`

That **didn't work** — it's just a decoy shown on screen.

![Login attempt with N3wPassword, which failed](../screenshots/22-login-mc-safesearch/login-n3wpassword-failed.png)

### Step 4: The real clue — his pet's name

The song's actual advice is to base your password on your **pet's name**. In the
video, MC SafeSearch's pet is called **"Mr. Noodles"**, and he spells it in
**leetspeak** (`o` → `0`). I didn't know the exact spelling/spacing, so I made a
small wordlist of every variation:

```
Mr Noodles / MrNoodles / Mr. Noodles / Mr.Noodles
Mr N00dles / MrN00dles / Mr. N00dles / Mr.N00dles
... (upper, lower and mixed case of each)
```

### Step 5: Try the variations

I tried the variations against the login. The one that worked was:

- **Email:** `mc.safesearch@juice-sh.op`
- **Password:** `Mr. N00dles`

The login succeeded, which solved the challenge.

![Successful login with password Mr. N00dles](../screenshots/22-login-mc-safesearch/login-success-mr-noodles.png)

## Why it works

This isn't a flaw in the app's code; it's a flaw in the **user's password
choice**. MC SafeSearch picked a password based on his pet's name, and that
information is public (it's literally in his own video). OSINT turns public,
seemingly harmless facts (pet names, birthdays, hobbies) into password guesses.

The small twist is that the video deliberately shows a fake password
(`N3wPassword`) as a red herring, while the *real* hint is the advice in the
lyrics. The leetspeak spelling just meant trying a handful of variations.

## What I learned

- OSINT is a real attack technique: public info about a person becomes material
  for guessing their secrets.
- Passwords based on personal details (pet, kids, team, birth year) are weak,
  even with letter→number swaps like `o`→`0`.
- When you know the *theme* of a password but not the exact spelling, a short
  targeted wordlist of variations is quick and effective.

## Remediation

**Vulnerability:** a guessable password derived from public personal
information. OWASP Top 10 **A07: Identification and Authentication Failures**.

How a developer (and user) should fix it:

1. **Encourage/enforce strong, random passwords** that aren't based on personal
   facts; a password manager makes this easy.
2. **Check new passwords** against common-password and breached-password lists,
   and reject obviously weak ones.
3. **Add multi-factor authentication**, so a guessed password alone isn't enough.
4. **Rate-limit and lock** login attempts to blunt the "try a wordlist" approach.
5. **Educate users** that personal details posted publicly can be used against
   their accounts.
