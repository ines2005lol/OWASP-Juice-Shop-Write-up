# Password Strength

- **Difficulty:** ⭐⭐
- **Category:** Broken Authentication
- **Date solved:** 2026-11-29

## The goal

Log in with the administrator's account **without using SQL injection** this
time. The point of the challenge is that the admin's password is so weak it can
simply be guessed.

## Background

A **brute-force** (or dictionary) attack means trying a long list of candidate
passwords against a login until one works. It only succeeds when the password is
weak and nothing stops you from guessing over and over (no rate limiting, no
lockout). Juice Shop's admin account has a weak, common password, and the login
endpoint doesn't limit attempts, so a wordlist attack gets in.

I already knew the admin's email from the **Login Admin** challenge:
`admin@juice-sh.op`. Here I just needed the password.

## What I did

### Step 1: Capture the login request

I logged in with the admin email and any password, and intercepted the
`POST /rest/user/login` request in Burp Suite. The body looks like:

```json
{"email":"admin@juice-sh.op","password":"..."}
```

### Step 2: Set up an Intruder attack

I sent the request to **Intruder** and marked the **password** value as the
single injection point (`§...§`), using a **Sniper** attack. Then I loaded a
wordlist of common passwords as the payload set.

![Burp Intruder with the password field marked as the payload position](../screenshots/19-password-strength/intruder-setup.png)

### Step 3: Run the attack and read the results

I started the attack. Intruder sends one login attempt per password in the list.
Most came back with the failure status; one stood out with **200 OK**:

```
Request 10   Payload: admin123   Status: 200
```

![Intruder results showing payload admin123 returned 200](../screenshots/19-password-strength/admin123-hit.png)

So the admin password is **`admin123`**. I logged in with
`admin@juice-sh.op` / `admin123`, which solved the challenge.

## Why it works

Two problems combine here:

1. **The password is weak.** `admin123` is one of the most common passwords in
   the world and is in every attacker's wordlist, so it falls almost instantly.
2. **There's no brute-force protection.** The login endpoint accepts unlimited
   attempts with no rate limiting, no account lockout and no CAPTCHA, so an
   attacker can try thousands of guesses quickly.

A failed login returns a different status/response than a successful one, which
lets the attacker spot the winning guess automatically.

## What I learned

- Burp **Intruder**'s Sniper mode automates "try this list of values in this one
  field".
- A strong password is pointless if everyone picks `admin123`. Weak passwords
  are a vulnerability in themselves.
- Rate limiting and lockouts are what actually stop online brute force, even
  against weak passwords.

## Remediation

**Vulnerability:** weak password + no brute-force protection. OWASP Top 10
**A07: Identification and Authentication Failures**.

How a developer should fix it:

1. **Enforce a strong password policy** (length, complexity) and reject common
   passwords by checking against a breached-password list.
2. **Rate-limit login attempts** per account and per IP.
3. **Lock or slow down** an account after several failed attempts (with
   exponential backoff or a temporary lockout).
4. **Add multi-factor authentication**, especially for admin accounts.
5. **Alert on suspicious activity**, like many failed logins in a short time.
