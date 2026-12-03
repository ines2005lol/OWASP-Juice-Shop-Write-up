# Payback Time

- **Difficulty:** ⭐⭐⭐
- **Category:** Improper Input Validation
- **Date solved:** 2026-12-03

## The goal

"Place an order that makes you rich." In other words, check out with a basket
whose **total price is negative**, so instead of paying, the shop effectively
*owes me* money.

## Background

Every line in the basket is `price × quantity`. Normally quantity is a small
positive number, so the total is always positive. But if the server lets me set a
**negative quantity**, that line becomes a negative amount — and if the whole
basket goes negative, the order total goes negative too.

The bug is **improper input validation**: the backend never checks that quantity
is a positive number before trusting it in the price maths.

## What I did

### Step 1: Look for a legitimate "refund" first

My first instinct was that the shop must *owe* me something somewhere — so I went
through order history, looked for a refund option, etc. There was nothing like
that. This isn't a feature, it's a validation flaw.

### Step 2: Try to make a price negative in the UI (can't)

I tried to change a product's price to something negative, but there's nowhere in
the interface to edit a price — the UI won't let me. So the price itself is a dead
end.

### Step 3: Tamper with the quantity in the request

The quantity, though, *is* mine to send. The basket updates each line with a
request like:

```
PUT /api/BasketItems/13
{ "quantity": -10 }
```

I intercepted that request and set the **quantity to a negative number** (`-10`):

![The PUT /api/BasketItems request body with quantity set to -10](../screenshots/11-payback-time/request-negative-quantity.png)

The server accepted it — no "quantity must be positive" check.

### Step 4: Run the order pipeline

I then just continued the normal checkout flow (address → delivery → payment →
place order). With the negative quantity in place, the line total came out
negative, and so did the whole order:

![Order summary with quantity -10, total price -18.91, challenge solved](../screenshots/11-payback-time/order-solved.png)

The order summary shows **Apple Juice × -10 = -19.90**, and a **Total Price of
-18.91** (even after the 0.99 delivery fee). OWASP popped the "Payback Time"
challenge — I placed an order that makes me rich.

## Why it works

The price calculation blindly multiplies `price × quantity` and trusts whatever
quantity the client sends. Because the server never validates that quantity is a
**positive integer**, a negative value flips the line into a credit. Nothing on
the way to checkout re-checks it, so the negative total sails all the way through
to a placed order.

The UI hides this because its own quantity controls only go up from 1 — but the UI
isn't the security boundary. The `PUT /api/BasketItems/:id` endpoint is, and it
doesn't enforce the rule.

## What I learned

- **Client-side limits aren't validation.** The quantity stepper never offers a
  negative number, but the API happily takes one. Anything the UI enforces must be
  re-enforced on the server.
- **Validate the type *and* the range.** Quantity should be a positive integer;
  "is it a number" isn't enough — zero and negatives have to be rejected too.
- Money maths is a classic spot for input-validation bugs: a single unchecked
  negative turns a charge into a payout.

## Remediation

**Vulnerability:** `PUT /api/BasketItems/:id` accepts a negative `quantity`, which
produces a negative line total and a negative order total. OWASP Top 10
**A03:2021 – Injection / Improper Input Validation** (unvalidated input used in a
price calculation).

How a developer should fix it:

1. **Validate quantity server-side:** require a positive integer (`>= 1`) and
   reject zero, negatives, and non-integers with a 400.
2. **Re-check at order placement:** recompute and validate every line total and
   the order total before the order is accepted, so a tampered value can't slip
   through later in the pipeline.
3. **Guard against negative totals:** treat any negative line or order total as an
   error, never a valid, payable order.
