# Weird Crypto

- **Difficulty:** ⭐⭐
- **Category:** Cryptographic Issues
- **Date solved:** 2026-11-29

## The goal

Use the **Contact** page (`/#/contact`) to **inform the shop** about an algorithm
or library it uses in a way it really shouldn't — i.e. point out a piece of
broken/misused cryptography in the application.

## Background

"Crypto" in a web app should mean proper, one-way, salted password hashing
(bcrypt/argon2) and real encryption. Juice Shop deliberately gets this wrong in
several places. The challenge is just about *recognising* one of those misuses
and reporting it through customer feedback.

## What I did

### Step 1: Dig through the frontend bundle

I searched the compiled `main.js` for anything crypto-ish. The clearest offender
is in the **Google OAuth login** flow. When a user logs in via OAuth, the app
creates/authenticates the account with a password it *derives from the email*:

```js
// account creation after OAuth
const a = btoa(o.email.split("").reverse().join(""));
this.userService.save({ email: o.email, password: a, passwordRepeat: a })

// and the matching login
this.userService.login({
  email: e.email,
  password: btoa(e.email.split("").reverse().join("")),
  oauth: true
})
```

So the "password" is just **Base64 of the reversed email address**. That's not
cryptography at all:

- **Base64 is encoding, not encryption/hashing** — it's fully reversible with no
  key.
- The input is the user's **email**, which is public. Anyone who knows the email
  can compute the password: `btoa(reverse(email))`.

### Step 2: Note the other weak crypto Juice Shop uses

The challenge accepts a report about any of the shop's dubious crypto choices, so
it's worth knowing the usual suspects (these live in the backend):

- **MD5** used for hashing — fast and broken, trivially brute-forced/rainbow-tabled.
- **hashids** — used to obfuscate IDs; it's reversible obfuscation, not a secret.
- **z85 / base85** — again just an encoding, not encryption.

### Step 3: Report it via the Contact form

I opened `/#/contact`, filled in the feedback, solved the CAPTCHA, and submitted
a comment naming the misused crypto (e.g. pointing out the Base64-as-password
trick and the use of **MD5 / hashids / z85** where real cryptography is needed).
Submitting feedback that names one of these solved the challenge.

## Seeing the MD5 weakness for myself

Before reporting, I confirmed one of the weak-crypto claims hands-on, so I knew
I wasn't just guessing. The clearest one to prove is the **MD5 password
hashing**.

### Step A: Grab the login token and decode it

After logging in, the app stores a **JWT** (JSON Web Token) as the `token`
cookie. A JWT is just three Base64 parts joined by dots, so anyone can read it —
it's signed, not encrypted. I copied the token value:

![Raw JWT token from the cookie](../screenshots/11-weird-crypto/jwt-cookie.png)

I pasted it into [jwt.io](https://www.jwt.io/), which decodes the payload. The
user object includes the account's stored **password hash**:

```
"email": "admin@juice-sh.op",
"password": "0192023a7bbd73250516f069df18b500",
"role": "admin"
```

![jwt.io showing the decoded payload with the admin password hash](../screenshots/11-weird-crypto/jwt-decoded.png)

### Step B: Identify and crack the hash

That `password` value is a 32-character hex string, the classic shape of an
**MD5** hash. I ran it through
[hashes.com's hash identifier](https://hashes.com/en/tools/hash_identifier),
which confirmed the algorithm **and** cracked it instantly, because MD5 is so
fast and so many rainbow tables exist:

```
0192023a7bbd73250516f069df18b500 - admin123 - Possible algorithms: MD5
```

![hashes.com identifying the hash as MD5 of "admin123"](../screenshots/11-weird-crypto/hash-md5.png)

So the shop stores passwords as plain **unsalted MD5**, and the admin password
is `admin123`. That's exactly the "algorithm it should not use the way it does".

### Step C: Report it

I opened `/#/contact` and submitted feedback naming **MD5** as the crypto the
shop shouldn't be using:

![Contact form reporting MD5](../screenshots/11-weird-crypto/contact-report.png)

## Why it works

The detection is loose on purpose: the shop just wants you to demonstrate you can
spot bad crypto. Each example above is a genuine anti-pattern:

- Encoding (Base64, z85) gives **zero confidentiality** — it only changes the
  representation.
- A password **derived deterministically from a public value** (the email) is no
  secret at all.
- **MD5** is far too fast and has known collisions, so it's unfit for password
  hashing.

## What I learned

- **Encoding ≠ encryption ≠ hashing.** Base64/z85 are reversible with no key;
  they protect nothing.
- Deriving secrets from public data (like an email) defeats the whole point of a
  password.
- Password storage needs a **slow, salted hash** (bcrypt, scrypt, argon2), never
  MD5/SHA1.

## Remediation

**Vulnerability:** misuse of encoding/weak hashing in place of real
cryptography. OWASP Top 10 **A02:2021 – Cryptographic Failures**.

How a developer should fix it:

1. **Never derive passwords from public data.** OAuth logins shouldn't set a
   guessable password at all — link the external identity instead.
2. **Hash passwords with a slow, salted KDF** (bcrypt/scrypt/argon2), not MD5.
3. **Don't treat encoding as security.** Base64/z85/hashids hide nothing; use
   proper authenticated encryption when confidentiality is required.
4. **Keep secrets secret** — anything reversible without a key is not a secret.
