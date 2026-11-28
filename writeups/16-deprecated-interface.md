# Deprecated Interface

- **Difficulty:** ⭐⭐
- **Category:** Security Misconfiguration
- **Date solved:** 2026-11-28

## The goal

Use a deprecated B2B interface that was not properly shut down.

## Background

The **Complaint** page (in the "Contact" section, available to logged-in users)
lets you attach a file to a complaint. That file upload is a leftover of an old
business-to-business (B2B) interface that used to accept data files like **XML**
and **YAML**. Those formats were supposed to be retired, but the upload still
accepts them. The challenge is to upload one of these deprecated file types.

## What I did

### Step 1: Read the upload code

I opened DevTools (F12), found the complaint component in `main.js`, and looked
at the `uploader` configuration. The interesting part was the list of allowed
file types:

```js
uploader = new Tt.l0({
    url: I.c.hostServer + "/file-upload",
    authToken: `Bearer ${localStorage.getItem("token")}`,
    allowedMimeType: ["application/pdf", "application/xml", "text/xml",
        "application/zip", "application/x-zip-compressed", "multipart/x-zip",
        "application/yaml", "application/x-yaml", "text/yaml", "text/x-yaml"],
    maxFileSize: 1e5
});
```

![uploader config in main.js listing XML and YAML MIME types](../screenshots/16-deprecated-interface/allowed-mimetypes.png)

The interface visibly only expects a **PDF** (and a ZIP). But the
`allowedMimeType` list still contains **XML** and **YAML** types. Those are the
deprecated formats from the old B2B interface.

### Step 2: Test each type

I tried uploading files of the different types in the list. The page's own
behaviour suggests only PDF/ZIP are meant to work, but when I uploaded an
**`.xml`** file, the server still accepted it, even though it isn't a type the
interface is supposed to take anymore. That upload solved the challenge.

## Why it works

The B2B interface was deprecated but never actually shut down. The old file
types were left in the `allowedMimeType` list, so the server keeps accepting
them. It's leftover functionality that nobody cleaned up.

This matters because XML (and YAML) parsers are a common source of serious bugs,
such as **XXE (XML External Entity)** attacks. Keeping an old XML upload alive
quietly re-exposes the app to those risks. (In Juice Shop this upload is the
entry point for the harder XXE challenges.)

## What I learned

- "Deprecated" is not the same as "removed". If the code still accepts it, it's
  still an attack surface.
- The frontend's accepted-types list (`allowedMimeType`) can reveal formats the
  UI doesn't advertise.
- Old data-file interfaces (XML/YAML) are worth attention, because their parsers
  often enable bigger attacks.

## Remediation

**Vulnerability:** a deprecated interface left enabled. OWASP Top 10 **A05:
Security Misconfiguration**.

How a developer should fix it:

1. **Actually remove retired features.** When an interface is deprecated,
   disable the endpoint and delete the code, don't just hide it from the UI.
2. **Restrict uploads to the types you truly need** (here, probably just PDF),
   and drop the rest from the allowlist.
3. **Validate on the server**, not only via the frontend's `allowedMimeType`.
4. **If XML parsing is required, harden it**: disable external entities and
   DTDs to prevent XXE.
5. **Keep an inventory of endpoints** so deprecated ones are tracked and closed
   on a schedule.
