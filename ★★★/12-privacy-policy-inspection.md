# Privacy Policy Inspection

- **Difficulty:** ⭐⭐⭐
- **Category:** Security through Obscurity
- **Date solved:** 2026-12-03

## The goal

"Prove that you actually read our privacy policy." The challenge wants me to find a
**hidden URL** that's concealed inside the privacy policy text, and then visit it.

## Background

The privacy policy page looks like a normal wall of legal text. But a handful of
words in it are secretly marked up with a special CSS class, `class="hot"`. Those
"hot" words, read in order, spell out a **path** on the site. Nothing about the
page tells you this — it's **security through obscurity**: a secret that's only
"safe" because you're not supposed to notice it.

Visiting the hidden path serves a private easter-egg asset, and reaching that path
is what solves the challenge.

## What I did

### Step 1: Open the privacy policy and inspect the markup

I opened the privacy policy page and looked at its HTML (DevTools → Elements, or
"View source" on the rendered content). Scattered through the text were spans like:

```html
<span class="hot">we</span> ... <span class="hot">may</span> ...
<span class="hot">also</span> ...
```

Most words are plain text; only the special ones carry `class="hot"`.

### Step 2: Collect every `hot` word, in order

I pulled out every word wrapped in `<span class="hot">` and read them top to
bottom. A quick way to list them is to run this in the DevTools console on the
privacy policy page:

```js
[...document.querySelectorAll('span.hot')].map(s => s.textContent).join('/')
```

Concatenated with `/` between them, the hidden words form a path:

```
we/may/also/instruct/you/to/refuse/all/reasonably/necessary/responsibility
```

### Step 3: Visit the hidden URL

I put that path on the end of the site root and navigated to it:

```
http://localhost:3001/we/may/also/instruct/you/to/refuse/all/reasonably/necessary/responsibility
```

> **Port gotcha:** my instance runs on **:3001** (Docker), not the `:3000` you'll
> see in most tutorials. The path has to be on the port my Juice Shop is actually
> served from, or the route never matches and the challenge won't register.

The server tried to serve a private asset for that exact route
(`assets/private/thank-you.jpg`) — that "thank-you" file only gets requested when
the path is correct — and OWASP marked the challenge solved:

![Score board showing Privacy Policy Inspection solved](../screenshots/12-privacy-policy-inspection/scoreboard-solved.png)

## Why it works

The hidden path isn't protected by anything — it's just **not advertised**. The
only "lock" is that the URL is scattered across the privacy policy in `hot`-classed
spans, hoping nobody inspects the page. Once you read the markup instead of the
rendered text, the secret is right there. That's the definition of **security
through obscurity**: hiding something is not the same as securing it.

## What I learned

- **View the source, not just the page.** Rendered text and the underlying HTML can
  carry very different information — CSS classes, comments, and hidden elements
  often leak things the UI never shows.
- A tiny console one-liner (`querySelectorAll` + `map` + `join`) beats hunting for
  highlighted words by eye.
- **Obscurity isn't a control.** A secret URL with no real authorization is found
  the moment someone looks closely; real protection needs authentication/authz,
  not hiding.
- Mind the **port** — copy a path from a writeup but point it at *your* instance's
  actual host/port, or it silently 404s and nothing triggers.

## Remediation

**Vulnerability:** sensitive/hidden functionality is "protected" only by being
undisclosed, with the location leaked in client-side markup. OWASP Top 10
**A05:2021 – Security Misconfiguration** (security through obscurity).

How a developer should fix it:

1. **Don't rely on secret URLs.** Any route that matters should enforce proper
   authentication and authorization, not depend on nobody finding it.
2. **Keep secrets out of client-delivered content.** Don't embed paths, tokens, or
   hints in HTML/CSS/JS that every visitor downloads.
3. **Treat obscurity as, at most, a thin extra layer** on top of real access
   controls — never as the control itself.
