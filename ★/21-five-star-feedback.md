# Five-Star Feedback

- **Difficulty:** ⭐
- **Category:** Broken Access Control
- **Date solved:** 2026-11-29

## The goal

Get rid of all **5-star** customer feedback.

## Background

The shop shows customer feedback (with star ratings) on the site. Deleting
feedback is an **administrator** action, available from the admin panel. So the
challenge is really about reaching and using an admin-only capability.

## What I did

### Step 1: Log in as admin

I logged in with the administrator account I already had from earlier
challenges:

- **Email:** `admin@juice-sh.op`
- **Password:** `admin123` (found in the **Password Strength** challenge)

### Step 2: Open the admin section

From the admin account I went to the **administration** page
(`http://localhost:3001/#/administration`, the hidden route from the **Admin
Section** challenge) and scrolled down to the **Customer Feedback** list. It
shows every feedback with its rating and a **delete (trash) button**.

### Step 3: Delete the 5-star feedback

I deleted each feedback that had a **5-star** rating using the trash button next
to it. Once the last 5-star entry was gone, the challenge was solved.

## Why it works

The admin panel exposes a delete button for customer feedback, and the server
honours the delete request. The whole thing hinges on being an administrator,
and getting admin here was easy because of the other weaknesses in the app (a
guessable admin password, a SQL-injectable login, and an admin page that's only
"hidden", not protected).

The deeper access-control issue: once someone reaches the admin role, they can
destroy other users' data (their feedback) with a single click, and there's no
extra safeguard around that destructive action.

## What I learned

- Challenges chain together: cracking the admin password (**Password Strength**)
  and finding the hidden admin route (**Admin Section**) are what make this one
  trivial.
- Administrative actions are high-value targets. Weak protection on the admin
  account puts everyone's data at risk, not just the admin's.
- Destructive actions (deleting records) deserve extra care: confirmation,
  logging, and tight access control.

## Remediation

**Vulnerability:** destructive admin capability reachable through weak access
control. OWASP Top 10 **A01: Broken Access Control**.

How a developer should fix it:

1. **Protect the admin account strongly** (strong password policy, MFA,
   brute-force protection), since it guards destructive actions.
2. **Enforce role checks server-side** on every admin endpoint, including the
   delete-feedback API, not just by hiding the UI.
3. **Log and audit** destructive actions so deletions can be traced and
   reviewed.
4. **Consider soft-deletes and confirmation** for data-destroying operations,
   so mistakes (or abuse) can be undone.
