# Home Bakery Kit

A complete online ordering system for home bakers who take orders over WhatsApp: a customer website, an owner's admin app that installs on her phone, zero-fee UPI payments, reviews, and a daily baking list. No monthly fees, no payment gateway charges, no app store.

Originally built for a real home bakery in Delhi NCR, which now runs its orders on it.

**Live demo:** [home-bakery-kit.netlify.app](https://home-bakery-kit.netlify.app) (owner's app: [/admin](https://home-bakery-kit.netlify.app/admin), just tap **Log in**) · Built by **Garveet Raj**

![Website](docs/screenshots/website-home.png)

| Cart with extras | UPI payment page | Review page | Owner's orders | Baking list |
|---|---|---|---|---|
| ![Cart](docs/screenshots/cart.png) | ![Payment](docs/screenshots/payment.png) | ![Review](docs/screenshots/review.png) | ![Orders](docs/screenshots/admin-orders.png) | ![Bake list](docs/screenshots/admin-bake.png) |

## The problem

Most home bakers take every order by phone: repeating the menu and prices, writing down sizes and messages, and chasing payments. Online stores and payment gateways charge fees that don't make sense for a small kitchen.

## How it works

1. **Customer** browses the menu, picks sizes, adds extras (candles, cake knife, a number candle with the age) and sends the order. WhatsApp opens with the full order typed out, and the order is saved to the database at the same time.
2. **Owner** sees it in her app and taps **Confirm & send payment link**. WhatsApp opens with a ready message: the bill, the payment link and a review link. If the customer asked for delivery, she adds the rider's actual Porter/Rapido charge as its own line.
3. **Customer** pays by UPI from the payment page (UPI app button, QR code or UPI ID). Direct UPI to the bakery, so **no gateway fees**.
4. **Owner** marks it paid and handed over. The **Bake** tab tells her exactly what to bake each day.
5. **Customer** rates the cake. Ratings under 5 stars can include a private note only the owner sees.

## Features

**Customer website**
- Photo menu with categories, search, sizes and sold-out states
- Cart with quantity buttons, a message for each cake, and extras with server-checked prices
- Custom cake request form
- Pickup-only ordering with an optional WhatsApp number (people often use different numbers for calls and WhatsApp)
- Dates always shown as dd/mm/yyyy, whatever the phone's language setting
- Reviews section with an honest average (shown from 5 reviews, counts every rating)
- Four themes (Noir, Atelier, Studio, Blush) and a configurable cake logo

**Owner's app (`/admin`, installable on a phone)**
- **Orders:** confirm or decline, send the payment link, add a delivery charge, mark paid and handed over, ask for a review
- **Bake:** per-day totals per cake and size, extras to pack, pickups by time slot with the message to write on each cake
- **Menu:** add cakes with a photo from her camera, edit prices, mark sold out, manage extras
- **Reviews:** read private notes, reply publicly, hide or show reviews (hidden reviews still count in the average)

## Tech stack

- Plain **HTML, CSS and JavaScript**: no framework and no build step, so it runs on any static host
- **Supabase**: Postgres database, login for the owner, photo storage
- **Netlify**: hosting (any static host works)
- WhatsApp click-to-chat links and UPI deep links (`upi://pay`) for ordering and payment

## Security design

- **Prices are calculated on the server.** A database trigger re-prices every order from the owner's menu, so an edited order or cart can't change the price. Unknown or sold-out items are flagged for the owner.
- **Row Level Security on every table.** Customers can only create orders. Reading orders, editing the menu and managing reviews require the owner's login.
- **Narrow public functions.** The payment page, review page and reviews section use small `SECURITY DEFINER` functions that return only what that page needs. For example, the payment page reads the amount from the database, so a payment link edited to a lower amount still shows the real amount.
- Only the public **publishable key** is used in the browser. The secret key is never needed.
- Customer-supplied status, delivery and price fields are overwritten by the trigger.

## Try it locally (demo mode)

With `supabaseUrl` and `supabaseKey` left empty in `config.js`, everything runs in demo mode: a sample menu, sample orders in the admin app, and nothing saved.

```bash
python3 -m http.server 8000
```

Open `http://localhost:8000` for the website and `http://localhost:8000/admin/` for the owner's app (in demo mode, just tap **Log in**). The payment page shows a clearly labelled sample whose QR code and button can't pay anyone.

## Setting it up for a bakery

1. **Supabase:** create a free project. In `setup.sql`, change `owner@example.com` to the owner's login, then run the whole file in **SQL Editor**. Create the same user under **Authentication → Users**.
2. **`config.js`:** fill in the bakery's name, logo letters, WhatsApp number, UPI ID, hours, and the Supabase URL and publishable key.
3. **Photos:** replace the stock photos. The owner can upload her own from the admin app.
4. **Deploy:** drag the folder into Netlify (or link this repo for automatic deploys). `_redirects` makes `/admin` work.
5. **Keep the database awake:** free Supabase projects pause after about a week without activity. A free daily ping (e.g. cron-job.org) to `<supabaseUrl>/rest/v1/cakes?select=name&limit=1&apikey=<publishable key>` prevents that.
6. **Owner's phone:** open `/admin`, log in, and use **Add to Home Screen** to install it like an app.

## Files

| File | What it is |
|---|---|
| `index.html` | Customer website |
| `admin/` | Owner's app (installable PWA): `index.html`, `manifest.webmanifest`, `sw.js`, icons |
| `pay.html` | UPI payment page, opened from the owner's payment link |
| `review.html` | Rating page, opened from the link in the confirmation message |
| `config.js` | All bakery settings, plus the demo menu and extras |
| `setup.sql` | Complete database setup: tables, security rules, pricing trigger, functions. Safe to re-run. |
| `photos/` | Stock photos used until the owner adds her own |
| `_redirects` | Netlify rule for the `/admin` address |

## Credits

- Cake photos: [Pexels](https://www.pexels.com/license/) (free to use). Replace them with the bakery's own photos for real use.
- Fonts: Google Fonts. QR codes: [qrcode-generator](https://github.com/kazuhikoarase/qrcode-generator). Database client: [supabase-js](https://github.com/supabase/supabase-js).
