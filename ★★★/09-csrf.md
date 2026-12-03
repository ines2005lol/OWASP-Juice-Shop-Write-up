# CSRF

- **Difficulty:** ⭐⭐⭐
- **Category:** Broken Access Control
- **Date solved:** 2026-12-03

## The goal

Change the name of a user by performing **Cross-Site Request Forgery (CSRF)**
from **another origin** — i.e. make the victim's own browser send a profile
update that *I* chose, from a page I control.

## Background

**CSRF** abuses the fact that a browser automatically attaches your cookies to
any request going to a site you're logged in to — even if that request was
triggered by a *different* website. So if an attacker's page quietly submits a
form to Juice Shop, the browser tags along your session cookie, and the server
thinks *you* made the change.

The vulnerable spot is the **server-rendered profile page** at `/profile` (not the
usual Angular/REST API). It's an old-style HTML form that:

- updates the username with a plain `POST /profile` (field `username`),
- authenticates **only** by the `token` cookie, and
- has **no anti-CSRF token** — nothing proves the request came from Juice Shop's
  own page.

That missing anti-CSRF token is the whole bug.

## What I did

### Step 1: Find the form that changes the username

The profile page posts the new username as a normal form submission
(`application/x-www-form-urlencoded`, field `username`), and the only thing
proving "who" is the `token` cookie. That's a perfect CSRF target.

### Step 2: Build the malicious page

A tiny HTML page that auto-submits a hidden form to `/profile`:

```html
<html>
  <body>
    <form action="http://localhost:3001/profile" method="POST">
      <input type="hidden" name="username" value="csrf-pwned">
    </form>
    <script>document.forms[0].submit();</script>
  </body>
</html>
```

If a logged-in user opens this, their browser POSTs to `/profile` **with their
cookie**, changing their username to `csrf-pwned`.

### Step 3: The origin has to be the *right* one

At first the username changed but the challenge **didn't register**. I tried
opening the page as a local `file://` and from a random online HTML editor — no
luck. Looking closer, the server doesn't just want *any* other origin: it checks
that the request's **`Origin`/`Referer` header contains a specific configured
site**, and that the username actually changed:

```
(origin OR referer) contains "://htmledit.squarefree.com"   AND   new username != old username
```

That configured site is **htmledit.squarefree.com** — the exact online editor the
challenge description links to. A `file://` page sends **no** `Origin`/`Referer`
at all, and another editor sends the wrong one, so neither counts. The attack
page has to be served **from htmledit.squarefree.com**.

### Step 4: Why a modern browser can't finish it

Even hosting it there, a current browser blocks the attack two ways (this is what
the challenge hint means by *"you probably need an older browser"*):

- **SameSite cookies.** Browsers now default cookies to `SameSite=Lax`, which
  **won't send** the session cookie on a cross-site `POST`. No cookie → the server
  doesn't know who you are → error. (Old browsers didn't enforce this.)
- **Mixed content.** The editor is **HTTPS** and Juice Shop is **HTTP**, so the
  browser blocks the cross-protocol POST.

### Step 5: Send the exact request the attack would produce

Since the browser protections are the only thing in the way — not the server —
I reproduced the **same request** that page would have sent, with the correct
header, using a tool (Burp/curl). Against a throwaway account I:

1. logged in to get a valid `token`,
2. sent `POST /profile` with `Origin: https://htmledit.squarefree.com`,
   the `token` cookie, and body `username=csrf-pwned`.

The server replied `302 → /profile`, the username changed, and OWASP marked the
challenge solved:

![Score board showing the CSRF challenge solved](../screenshots/09-csrf/scoreboard-solved.png)

## Why it works

The `/profile` update trusts the **ambient cookie** and nothing else — there's no
secret, per-request anti-CSRF token that only Juice Shop's real page would know.
So any page that can make the browser fire a `POST` with that cookie can change
the victim's profile. The `Origin` check here is just the **challenge's way of
proving** the request came from the designated external editor, not a real
defence.

## What I learned

- CSRF works because cookies are attached **automatically** — the server can't
  tell a real page from a forged one without an anti-CSRF token.
- `SameSite=Lax` (now the browser default) is a big part of why classic CSRF is
  much harder today; it stops the cookie from going on cross-site POSTs.
- The request is what matters, not the tool: once I knew the one header the server
  checks (`Origin` = the configured editor), sending that exact request solved it.

## Remediation

**Vulnerability:** state-changing `POST /profile` with no anti-CSRF protection,
relying only on the session cookie. OWASP Top 10 **A01:2021 – Broken Access
Control** (CSRF).

How a developer should fix it:

1. **Use an anti-CSRF token:** a secret, per-session token that must be submitted
   with the form and validated server-side, so a forged page can't guess it.
2. **Set `SameSite=Strict` (or `Lax`) on the session cookie**, so it isn't sent
   on cross-site requests in the first place.
3. **Check `Origin`/`Referer`** against the app's own URL and reject mismatches
   for state-changing requests.
