# Upload Size

- **Difficulty:** ⭐⭐⭐
- **Category:** Improper Input Validation
- **Date solved:** 2026-12-04

## The goal

Upload a file **larger than 100 kB** through the complaint upload.

## Background

The upload lives on the **Complaint** page (in the "Contact" section, for
logged-in users). Reading the uploader config in `main.js` shows a size cap:

```js
uploader = new Tt.l0({
    url: I.c.hostServer + "/file-upload",
    ...
    maxFileSize: 1e5   // 100000 bytes = 100 kB
});
```

`maxFileSize` is enforced by the **frontend** (the ng2-file-upload widget)
*before* the request is sent. Anything over 100 kB is simply never uploaded by
the page. But a browser-side limit is only a suggestion: the real request is
just HTTP, and I can edit it after the page has done its check.

## What I did

I used Burp to send a normal upload and then fatten it past the limit.

1. On the Complaint page, attach a **small PDF** (well under 100 kB) and submit,
   with Burp intercepting.
2. Catch the `POST /file-upload HTTP/1.1` request (or send it to **Repeater**).
3. In the multipart body — the part after the PDF header, inside the file
   content — **paste a large block of text** so the whole file comfortably
   exceeds **100 kB**. The file part still says `filename="text.pdf"` and
   `Content-Type: application/pdf`, so it stays a valid PDF upload; it's just
   bigger than the frontend would have allowed.
4. Forward / send the request.

![Burp request for a text.pdf upload with the PDF body padded out past 100 kB](../screenshots/15-upload-size/burp-oversized-pdf.png)

The server accepted the oversized file, which solved **Upload Size**.

## Why it works

The 100 kB cap is checked **only in the browser**. The server trusts that the
request already respects that limit and doesn't re-check the size itself, so
once I build the request by hand (in Burp) the limit isn't enforced at all.
Client-side validation is for user convenience, never for security — the client
controls every byte it sends.

## What I learned

- **Client-side limits (size, type, length) are trivially bypassable.** If the
  rule matters, the server has to enforce it too.
- Burp turns "the page won't let me" into "the page's opinion doesn't matter" —
  intercept the request and change whatever the UI blocked.
- Padding the body is enough; I don't need a genuinely large file, just a
  request whose byte count crosses the threshold.

## Remediation

**Vulnerability:** file-size limit enforced only on the client. OWASP Top 10
**A04:2021 – Insecure Design** / improper input validation.

How a developer should fix it:

1. **Enforce the size limit on the server** (e.g. multer's `limits.fileSize`),
   and reject anything above it with a clear error.
2. **Never rely on the frontend** for size, type, or content checks — treat
   every incoming request as attacker-controlled.
3. **Cap the request body** at the web-server/proxy layer as a backstop against
   huge uploads (defence in depth, and protection against resource-exhaustion).
