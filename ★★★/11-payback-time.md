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

## Another way to solve it (negative *price* via the accounting page)

The route above tampers with the **quantity**. There's a second way that attacks
the **price** instead — by first becoming a user who's allowed to edit prices.

1. **Find the hidden accounting page.** Reading the client-side bundle
   (`main.js`) reveals an `/#/accounting` route. Visiting it as a normal user just
   gives an authorization error — it's meant for staff only.
2. **Find an account that can reach it.** The accountant's email,
   `accountant@juice-sh.op`, turns up in the product comments. That's the account
   with pricing permissions.
3. **Log in as the accountant with SQL injection.** Reusing the login-injection
   trick, but targeting that specific account. The neat detail here is using
   **`AND`** instead of `OR` so the injection pins the login to the accountant's
   row specifically, e.g. a payload shaped like
   `' AND email='accountant@juice-sh.op'--`.
4. **Edit the price (negative) via the API.** On the accounting page you *can* edit
   prices, but typing a negative value gets clamped to zero in the UI. So intercept
   the price-update request in Burp and set the **price** to a negative number —
   the server accepts it.
5. **Buy the negative-priced product.** Purchasing it then credits the account
   instead of charging it — same "payback" result, reached through a price flip
   rather than a quantity flip.

Same underlying lesson: the server trusts a client-supplied money value (here the
price) that it should have validated. This route just adds a **broken access
control** step (SQLi into a privileged account) on top of the **improper input
validation**. *(I solved the challenge with the negative-quantity method above;
this is the alternative path for completeness.)*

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
