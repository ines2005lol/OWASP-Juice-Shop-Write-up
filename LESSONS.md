# Lessons I learnt

General things I picked up along the way that aren't tied to a single challenge —
conventions, standards, and tricks worth remembering for next time.

## `security.txt` (RFC 9116)

**What:** A plain-text file at `/security.txt` (and `/.well-known/security.txt`)
that tells security researchers how to report issues and where to find more
security info. Standardised as [RFC 9116](https://www.rfc-editor.org/rfc/rfc9116).

**Why it matters:** It's a great *first stop* when looking at any target. Fields
I saw on Juice Shop's version:

- `Contact:` — how to report a vulnerability (email).
- `Encryption:` — a PGP key to encrypt your report.
- `Acknowledgments:` — page thanking researchers.
- `Expires:` — when the file should be considered stale.
- `Csaf:` — a link to the site's **CSAF** security-advisory feed
  (`/.well-known/csaf/provider-metadata.json`), which led straight to the
  advisory files in the **Security Advisory** challenge.

**Takeaway:** When I start on a new site, check `/security.txt` — it often links
to other standard, well-known endpoints worth following.

First met in: [Security Advisory](★★★/16-security-advisory.md).
