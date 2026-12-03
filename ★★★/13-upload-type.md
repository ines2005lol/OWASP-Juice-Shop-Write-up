# Upload Type

- **Difficulty:** ⭐⭐⭐
- **Category:** Improper Input Validation
- **Date solved:** 2026-12-04

## The goal

Upload a file that has **no `.pdf` or `.zip` extension**.

## Background

The only place a customer can upload a file is the **Complaint** page (in the
"Contact" section, for logged-in users). The form is presented as a PDF-only
invoice upload, and the file picker filters to those types. Behind it, the
`/file-upload` endpoint is meant to accept only **PDF** and **ZIP** files — but
the server-side check isn't strict enough, so other types slip through.

## Why the complaint page caught my attention

A file upload is always worth a close look: it's where the client hands the
server something to parse. Reading the uploader config in `main.js` showed that
the `allowedMimeType` list is much wider than the PDF/ZIP the UI advertises —
it also allows **XML** and **YAML** MIME types:

```js
allowedMimeType: ["application/pdf", "application/xml", "text/xml",
    "application/zip", "application/x-zip-compressed", "multipart/x-zip",
    "application/yaml", "application/x-yaml", "text/yaml", "text/x-yaml"]
```

That gap is the opening: an `.xml` file has a MIME type the filter accepts, but
an extension that is neither `.pdf` nor `.zip`.

## What I did

The browser's file picker won't let me choose a type it filters out, so I made
the upload in the page normally and then **rewrote it in Burp Repeater**.

1. On the Complaint page, attach any **PDF** and submit, with Burp intercepting.
2. Find the `POST /file-upload HTTP/1.1` request and send it to **Repeater**
   (`Ctrl+R`).
3. In the multipart body, change the file part so the name and type point at an
   XML file instead of the PDF:
   - `filename="file.pdf"` → `filename="file.xml"`
   - `Content-Type: application/pdf` → `Content-Type: text/xml`
   - body → `<xml></xml>`
4. Send the request.

![Burp Repeater request with the file part rewritten to filename="file.xml", Content-Type: text/xml and body `<xml></xml>`](../screenshots/13-upload-type/burp-repeater-xml.png)

The server accepted a file whose extension is **not** `.pdf` or `.zip`, which
solved **Upload Type**.

> Note: because the file I sent is also **XML**, this same upload also solves the
> **Deprecated Interface** (⭐⭐) challenge — one request, two challenges. A tiny
> `<xml></xml>` body is enough; the point here is only the *extension*, not any
> payload.

## Why it works

The upload is only properly validated for the happy path (PDF/ZIP). The
server's type/extension checking is too loose, so a file with a different
extension that still matches one of the over-broad allowed MIME types gets
through. This is **improper input validation**: the server trusts that the
request matches what the UI is supposed to send, instead of enforcing the rule
("only `.pdf` or `.zip`") itself.

## What I learned

- The frontend file picker is **not** a security control — anything it blocks
  can be bypassed by crafting the request directly in Burp.
- A too-wide `allowedMimeType` list is a smell: it reveals accepted types the UI
  never offers.
- One crafted upload can trip **multiple** challenges when the file matches
  several weaknesses at once (here: wrong extension *and* a deprecated type).

## Remediation

**Vulnerability:** improper validation of uploaded file type. OWASP Top 10
**A03: Injection** family / improper input validation (closely tied to
**A05: Security Misconfiguration** for the over-broad allowlist).

How a developer should fix it:

1. **Enforce the rule on the server**, not just in the UI: reject anything whose
   extension isn't exactly `.pdf` or `.zip`.
2. **Validate the real content**, not just the client-supplied `Content-Type` and
   filename (check magic bytes / file signature).
3. **Trim the `allowedMimeType` allowlist** down to only what's genuinely needed.
4. **Don't trust the request to match the form** — the client controls every
   byte of a multipart upload.
