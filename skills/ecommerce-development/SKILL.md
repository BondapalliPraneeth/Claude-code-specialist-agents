---
name: ecommerce-development
description: Guides design and implementation of online stores, covering products, inventory, cart, checkout, orders, shipping, Cash on Delivery, payment integration, administration, security, testing and launch. Use when building, extending or reviewing any e-commerce website, shop backend or order flow.
argument-hint: "[feature or stage]"
---

# E-commerce Development

Build a store in the right order, with stock, money and orders always consistent.

## When to use

- Starting a store, adding a commerce feature, or reviewing an order flow.

First consider whether a hosted platform would meet the need at a lower total cost. Custom code is justified by unusual requirements, integration needs or learning goals.

## Workflow

1. **Inspect or define** the stack, product types, regions, currency, tax, shipping, payment methods and administrators. Ask about anything that changes the data model.
2. **Build in stages.** Finish and test one before starting the next.

   | Stage | Build | Done when |
   |---|---|---|
   | 1 Catalogue | categories, products, variants, images, search | customers find an item, and administrators can edit it |
   | 2 Stock | quantity per variant, adjustments with reasons | concurrent orders cannot oversell |
   | 3 Cart | guest and signed-in carts, merge at login | price and stock are checked again on every view |
   | 4 Checkout | address, serviceability, shipping, COD | the server calculates the total, and a repeated submit creates one order |
   | 5 Orders | states, history, cancellation, notifications | only allowed state changes succeed |
   | 6 Shipping | shipment, label, tracking, returns | carrier failure never loses an order |
   | 7 Administration | roles, orders, stock, reports, audit log | every admin action is authorised on the server |
   | 8 Payments | hosted payment, webhooks, refunds | an order is paid only after server-side verification |

3. **Apply the core rules** below to every stage.
4. **Test, secure and launch** using the checklists.

## Core rules

- Store money as integer minor units or an exact decimal, never as floating point.
- Never trust price, discount, shipping or total from the browser.
- Copy product name, price, tax and address into the order. Later product edits must not change old orders.
- Create the order and change the stock in one transaction, with an idempotency key.
- Keep three separate states: order, payment and fulfilment.
- Typical order path: `pending`, `confirmed`, `packed`, `shipped`, `delivered`, with `cancelled` and `returned` where allowed.
- Put carriers and payment providers behind an interface. Check their current official documentation before coding.

## Cash on Delivery

COD orders begin as unpaid. Confirm the phone number, check that the pincode supports COD, and consider a value limit. Mark cash as collected only from carrier or settlement data, and reconcile payouts. Handle refused deliveries by restoring stock after inspection.

## Online payments

Use the provider's hosted checkout so that card data never reaches your server. Verify signatures on the server, treat webhooks as the source of truth, process each event once, and support refunds. Test in sandbox mode only.

## Checklists

**Test**: last item bought by two people, double submit, price change during checkout, invalid coupon, unserviceable address, carrier or payment timeout, duplicate webhook, cancellation at each state, access to another customer's order.

**Security**: server-side authorization, rate limits on login, OTP and checkout, input validation, safe image upload, secrets on the server, masked personal data in logs, dependency audit.

**Launch**: HTTPS, backups with a tested restore, error monitoring, order alerts, policy pages, tax and licence checks by a qualified person, a small real order, a rollback plan.

## Output

- Current stage and design decisions, with reasons.
- Working code or a specification for the stage.
- Test results that were actually obtained.
- Remaining risks and the next stage.

## Safety boundaries

- Do not create real orders, shipments, charges or refunds without explicit approval.
- Never store card numbers or commit provider credentials.
- Do not claim that payment integration exists until it is built and tested.
- Do not invent product claims, reviews, discounts or legal advice.
- Get approval before destructive data changes.
