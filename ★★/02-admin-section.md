# Admin Section

- **Difficulty:** ⭐⭐
- **Category:** Broken Access Control

- **Date solved:** 2026-11-28

## The goal

Access the administration section of the store.

## Background

Juice Shop is an Angular single-page app. All its pages (routes) are defined in
the JavaScript bundle `main.js`. The menu only shows the routes meant for normal
customers, but every route still exists in the code, including the hidden ones.
There's no link to the admin page in the interface, so you have to find its
address yourself.

## What I did

### Step 1: Find the hidden route in the source

I opened DevTools, looked at `main.js`, and searched the route table. One entry
pointed at an administration page:

```js
, ep = [{
    path: "administration",
    component: mr,
    canActivate: [ae]
}, {
```

![administration route defined in main.js with a canActivate guard](../screenshots/02-admin-section/administration-route.png)

So the admin page lives at the path **`administration`**. The `canActivate: [ae]`
is a route **guard** that is supposed to check your permissions before letting
you in.

### Step 2: Visit the route directly

I'm already logged in as the admin (from the **Login Admin** challenge), so I
just typed the route into the address bar:

```
http://localhost:3001/#/administration
```

The administration page loaded, showing the registered users and customer
feedback, which solved the challenge.

## Why it works

The admin page isn't linked anywhere in the menu, which is a form of **security
through obscurity**: hiding something instead of actually protecting it. But the
whole route table ships to the browser inside `main.js`, so the hidden path is
one search away.

The route does have a guard (`canActivate`), but a client-side guard only
decides what the Angular app *renders*. It runs in the user's browser, so it
isn't real protection. The actual protection has to be on the server, on the
API calls the admin page makes.

## What I learned

- Hidden menu items are not access control. Every Angular route is readable in
  the JS bundle.
- `canActivate` guards are a UX feature, not a security boundary. They live in
  the browser.
- Reading `main.js` is a reliable way to discover undocumented pages and
  endpoints.

## Remediation

**Vulnerability:** broken access control on an administrative page. OWASP Top 10
**A01: Broken Access Control**.

How a developer should fix it:

1. **Enforce authorisation on the server.** Every API endpoint the admin page
   uses must check the caller's role on the server before returning data, not
   rely on the frontend to hide the page.
2. **Don't depend on hidden links or client-side guards** for security. Treat
   them as convenience only.
3. **Return 401/403** for any admin API call made by a non-admin user.
4. **Apply least privilege**, so even if the page loads, it exposes nothing to
   a user who lacks the role.
