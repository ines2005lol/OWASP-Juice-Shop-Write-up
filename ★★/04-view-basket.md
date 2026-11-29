# View Basket

- **Difficulty:** ⭐⭐
- **Category:** Broken Access Control (IDOR)
- **Date solved:** 2026-11-28

## The goal

View another user's shopping basket.

## Background

When you open your basket, the app calls `GET /rest/basket/<id>`, where `<id>`
is *your* basket's number. The server returns the contents of that basket. The
weakness here is that the server hands back whatever basket ID you ask for,
without checking that the basket actually belongs to you. That's an **IDOR**
(Insecure Direct Object Reference): the object (the basket) is referenced
directly by an ID you can change.

## What I did

### Step 1: Capture my own basket request

I turned on **Intercept** in Burp Suite and opened my basket. Burp caught the
request:

```
GET http://localhost:3001/rest/basket/6
```

So my basket was number **6**.

![Burp Intercept showing GET /rest/basket/6](../screenshots/04-view-basket/intercept-basket.png)

### Step 2: Change the basket ID

I sent the request to **Repeater** and changed the ID from `6` to `1`:

```
GET http://localhost:3001/rest/basket/1
```

The server replied **200 OK** with the full contents of basket **1**, which
isn't mine. That solved the challenge.

![200 OK response returning basket 1's products](../screenshots/04-view-basket/basket-response.png)

## Why it works

The `/rest/basket/<id>` endpoint trusts the ID in the URL. It checks that I'm
logged in, but not that the basket I'm asking for is *my* basket. Because basket
IDs are simple sequential numbers (1, 2, 3, …), I can just change the number and
read anyone's basket.

The login session identifies me, but the server never compares the logged-in
user against the owner of the requested basket.

## What I learned

- Being logged in (authentication) is not the same as being allowed
  (authorisation). The server has to check both.
- Any ID in a URL (`/basket/6`, `/order/42`, `/user/3`) is worth changing to
  see if the server checks ownership.
- Sequential numeric IDs make these bugs easy to exploit, because you can guess
  valid values by counting.

## Remediation

**Vulnerability:** Insecure Direct Object Reference. OWASP Top 10 **A01: Broken
Access Control**.

How a developer should fix it:

1. **Check ownership on every request.** Before returning basket `<id>`, confirm
   it belongs to the currently logged-in user; otherwise return **403**.
2. **Derive the basket from the session** where possible (the user's own basket)
   instead of trusting an ID from the URL.
3. **Don't rely on IDs being secret or hard to guess.** Access control must be
   enforced server-side regardless of the ID format.
4. **Apply the same check to every object endpoint** (orders, addresses, cards),
   not just baskets.
