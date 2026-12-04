# Security Advisory

- **Difficulty:** ⭐⭐⭐
- **Category:** Miscellaneous
- **Date solved:** 2026-12-04

## The goal

The shop uses a library with a **known, published vulnerability** (one that has
a security advisory, with the Juice Shop listed as affected, but no fix yet).
I have to **inform the shop about a suitable checksum** as proof I did my due
diligence — i.e. find the official advisory file and submit its checksum.

## Background

Responsible projects publish machine-readable security info in standard,
well-known locations:

- **`/security.txt`** (RFC 9116) — a plain-text file that tells researchers how
  to report issues and where to find more security data.
- **CSAF** (Common Security Advisory Framework) — a standard format for
  publishing security advisories as JSON, served under `/.well-known/csaf/`.

I'd never looked at `security.txt` before this challenge — it turned out to be
the thread that unravels the whole thing.

## What I did

### Step 1: Read `/security.txt`

I visited `http://localhost:3001/security.txt`. Among the usual fields (Contact,
Encryption, Acknowledgments…) there's a **`Csaf:`** entry pointing at the
project's CSAF provider metadata:

```
Csaf: http://localhost:3000/.well-known/csaf/provider-metadata.json
```

![security.txt listing a Csaf provider-metadata URL](../screenshots/16-security-advisory/security-txt.png)

### Step 2: Follow the CSAF provider metadata

Opening `provider-metadata.json` gives a **`directory_url`** — where the actual
advisories live:

```json
"distributions": [
  { "directory_url": "http://localhost:3000/.well-known/csaf/" }
]
```

![provider-metadata.json with a directory_url](../screenshots/16-security-advisory/provider-metadata.png)

### Step 3: Browse the advisory directory

Under `/.well-known/csaf/` the advisories are foldered by year. In **`2017/`**
there's the advisory file (plus its signature and checksum siblings):

- `juice-shop-sa-20200513-express-jwt.json` — the advisory itself
- `…-express-jwt.json.asc` — PGP signature
- `…-express-jwt.json.sha512` — **the checksum**

![csaf/2017 directory listing with the express-jwt advisory and its .sha512](../screenshots/16-security-advisory/csaf-directory.png)

The advisory is for a known **`express-jwt`** vulnerability — exactly the
"known affected, fix pending" situation the challenge describes.

### Step 4: Grab the checksum

Opening the `.sha512` file gives the SHA-512 of the advisory JSON:

```
7e7ce7c65db3bf0625fcea4573d25cff41f2f7e3474f2c74334b14fc65bb4fd26af802ad17a3a03bf0eee6827a00fb8f7905f338c31b5e6ea9cb31620242e843  juice-shop-sa-20200513-express-jwt.json
```

![the .sha512 file showing the advisory's checksum](../screenshots/16-security-advisory/checksum-sha512.png)

### Step 5: Inform the shop

I opened the **Contact** page (`/#/contact`) and submitted feedback containing
that checksum. Handing over the advisory's checksum is the "proof of due
diligence", and it solved the challenge.

## Why it works

The whole point is a **recon chain through standard, well-known endpoints**:
`security.txt` → CSAF `provider-metadata.json` → the advisory directory → the
checksum. None of it is hidden; it's all served from predictable paths that
exist precisely so security researchers can find them. The challenge rewards
knowing those conventions exist and following them to the right artifact.

## What I learned

- **`security.txt` is a real standard** (RFC 9116) and a great first stop on any
  target: it points at contacts, encryption keys, and — here — a CSAF feed.
  (Added to [LESSONS.md](../LESSONS.md).)
- **CSAF** advisories live under `/.well-known/csaf/` and are the machine-readable
  way projects publish "we're affected by CVE-X" notices.
- Each advisory ships with a **`.sha512` checksum** and a **`.asc` signature** so
  consumers can verify integrity and authenticity.
- Recon often means **following links between standard files**, not brute-forcing.

## Remediation

This challenge is really about *good* practice rather than a bug — the shop is
doing the right thing by publishing `security.txt` and CSAF advisories. The
underlying lesson for developers:

1. **Publish a `security.txt`** so researchers know how to reach you.
2. **Track your dependencies' advisories** (CSAF / CVE feeds) and act on
   "known affected" notices promptly.
3. **Don't let a published advisory sit without a fix** — a disclosed, unpatched
   dependency (here `express-jwt`) is a standing risk. Maps loosely to OWASP Top
   10 **A06:2021 – Vulnerable and Outdated Components**.
