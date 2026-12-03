# Manipulate Basket

- **Difficulty:** ⭐⭐⭐
- **Category:** Broken Access Control
- **Date solved:** 2026-12-03

## The goal

Put an **additional product into another user's shopping basket** — add an item
to a basket that isn't mine.

## Background

When you add a product to your cart, the app sends a request like:

```json
POST /api/BasketItems
{ "ProductId": 1, "BasketId": "6", "quantity": 1 }
```

- `BasketId` — which basket the item goes into.
- `ProductId` — the product being added.

My own basket has a specific id (say `6`). The obvious attack is to just swap in
**someone else's** `BasketId` — that's an **IDOR** (Insecure Direct Object
Reference): the id is a predictable number and the server should check it belongs
to *me* before letting me write to it.

The twist here is that Juice Shop **does** have that check — but it checks the
wrong thing, and the check can be defeated with **HTTP Parameter Pollution**.

## What I did

### Step 1: Capture a normal "add to basket" request

I added a product to my own cart and intercepted the request in Burp. It posted my
own `BasketId`, and the server replied **200** — the item landed in my basket.

### Step 2: Try the obvious IDOR (and get blocked)

I changed the `BasketId` to a **different** user's basket id and resent it. The
server rejected it — it checks that the `BasketId` in the request matches the
basket tied to *my* session token, so a plain id swap doesn't work.

### Step 3: Bypass the check with HTTP Parameter Pollution

Instead of sending one `BasketId`, I sent **two** — my own first, then the
victim's:

```json
{ "ProductId": 1, "BasketId": "6", "BasketId": "3", "quantity": 1 }
```

The trick is that two different parts of the server read `BasketId`
**differently**:

- the **access-control check** reads the **first** `BasketId` (`6`, my own) — so
  it sees a basket I'm allowed to touch and passes,
- the **database insert** reads the **second** `BasketId` (`3`, the victim's) — so
  the item is actually written into *their* basket.

The security check validates one value while the operation uses another. The
server replied **200**, and the product was added to the other user's basket.

### Step 4: Verify

I checked the target user's basket and the extra product was sitting in it, which
solved the challenge:

![Score board showing the Manipulate Basket challenge solved](../screenshots/10-manipulate-basket/scoreboard-solved.png)

## Why it works

Two bugs stack up:

1. **IDOR** — `BasketId` is a guessable number and the app trusts the client to
   send the "right" one, so in principle you can point at anyone's basket.
2. **HTTP Parameter Pollution** — the app doesn't agree with itself on what a
   duplicated parameter means. Because the **authorization check** and the
   **write** pick *different* occurrences of `BasketId`, I can show the check a
   value I'm allowed to use while the write targets a value I'm not. The check
   becomes meaningless: it guards the first id, but the second id is the one that
   matters.

## What I learned

- **HTTP Parameter Pollution** is a real bypass: when you repeat a parameter,
  different layers (framework, validator, ORM, raw query) may pick the first, the
  last, or join them — and if two layers disagree, a security check can be slipped.
- An authorization check is only as good as the value it checks. If the code
  validates one copy of a field but *acts on* another, the check protects nothing.
- IDOR + a parsing quirk together are stronger than either alone — the IDOR gives
  the target, the pollution gets past the guard.

## Remediation

**Vulnerability:** the basket write authorizes against one `BasketId` but operates
on another when the parameter is duplicated, allowing writes to a basket the user
doesn't own. OWASP Top 10 **A01:2021 – Broken Access Control** (IDOR + HTTP
Parameter Pollution).

How a developer should fix it:

1. **Reject duplicated parameters:** treat a repeated `BasketId` as a malformed
   request (400) rather than silently picking one copy.
2. **Derive the basket from the session, not the request body:** look up the
   caller's basket from their authenticated token and ignore any client-supplied
   `BasketId`, so there's nothing to tamper with.
3. **Authorize the exact value you use:** if an id must come from the request,
   validate and use the *same* resolved value for both the ownership check and the
   write — never check one and act on another.
