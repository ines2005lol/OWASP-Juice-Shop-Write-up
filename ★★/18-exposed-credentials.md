# Exposed Credentials

- **Difficulty:** ⭐⭐
- **Category:** Sensitive Data Exposure
- **Date solved:** 2026-11-29

## The goal

Find and use the credentials that the application accidentally ships in its own
code.

## Background

Angular apps are compiled into a JavaScript bundle (`main.js`) that is sent to
every visitor's browser. Anything a developer hardcodes into the frontend, like
a password left in for testing, ends up in that file, readable by anyone who
opens DevTools. The challenge is to find such a leaked login and use it.

## What I did

### Step 1: Search the frontend code

I opened DevTools (F12), went to the **Sources** tab, and searched `main.js`
for words like **`credentials`**, **`test`** and **`password`**. The search
turned up a pair of hardcoded values:

```js
testingUsername = "testing@juice-sh.op";
testingPassword = "IamUsedForTesting";
```

![Hardcoded testingUsername and testingPassword in main.js](../screenshots/18-exposed-credentials/testing-credentials.png)

These are a real username and password left in the shipped code, meant for
internal testing.

### Step 2: Use the credentials

I went to the **Login** page and signed in with:

- **Email:** `testing@juice-sh.op`
- **Password:** `IamUsedForTesting`

The login succeeded, which solved the challenge.

## Why it works

The frontend bundle is public: it's downloaded by every browser that visits the
site. A developer left a working set of test credentials inside it, probably to
make their own testing easier. Because the bundle ships to everyone, so do the
credentials. Anyone willing to read `main.js` (or just search it for obvious
keywords) gets a valid account for free.

Minifying the code doesn't help: the variable names got shortened, but the
string values `"testing@juice-sh.op"` and `"IamUsedForTesting"` are still there
in plain text.

## What I learned

- Everything in the frontend is public. The browser has to read it, so an
  attacker can too.
- Searching the JS bundle for keywords like `password`, `secret`, `token`,
  `key`, `test` and `admin` is a fast way to find leaked secrets.
- Minification is not security. It makes code smaller, not hidden.

## Remediation

**Vulnerability:** hardcoded credentials exposed in client-side code. OWASP Top
10 **A07: Identification and Authentication Failures** (and related to **A05:
Security Misconfiguration**).

How a developer should fix it:

1. **Never put credentials or secrets in frontend code.** Anything in the
   browser bundle is public.
2. **Remove test accounts from production**, or disable them entirely before
   shipping.
3. **Keep secrets on the server**, in environment variables or a secrets
   manager, never committed to the repo or the client bundle.
4. **Rotate any credential that has been exposed**, since it must now be treated
   as compromised.
5. **Scan the codebase for secrets** (e.g. with a pre-commit secret scanner) so
   leaks are caught before release.
