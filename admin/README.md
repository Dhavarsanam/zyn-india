# ZYN Admin

Web admin panel for the ZYN app — React + JavaScript (Vite). It manages the same things the app has: Cars, Bikes, Phones, Electronics and Properties ads, app users and their subscriptions, dealers / agents / builders, reports, reviews, chats, the catalog and app settings.

## Run

```bash
cd admin
npm install
npm run dev
```

Opens at http://localhost:5174. Demo login: `admin@zyn.in` / `admin123`.

## AI (Claude)

The admin has ZYN AI, powered by Claude (`claude-opus-5-5`). To turn it on:

1. Get an API key at https://console.anthropic.com.
2. Copy `.env.example` to `.env` in this folder and set `ANTHROPIC_API_KEY=...`.
3. Restart `npm run dev`.

The key is only read on the server (`server/ai.js`, run inside the Vite dev server), never sent to the browser. Don't commit `.env`.

| Where | What the AI does |
| --- | --- |
| AI assistant (sidebar) | Chat about your data in English, தமிழ் or Tanglish — “Which pending ads should I review first?”, “Chennai la evlo car ads irukku?” |
| Listings › an ad › **AI check** | Approve / needs changes / reject, risk level, issues, price against similar live ads, a better title (one click to use it) |
| Reports › **AI suggest** | Dismiss / remove ad / block seller with the reason and a message for the seller; one click applies it |
| Chats › a chat › **AI scam check** | Risk level and warning signs (advance payment, UPI, courier charges…); flag the chat from there |
| Dealers › a dealer › **AI verification check** | Checklist (GSTIN format, address vs ads, reviews, reports) and whether to verify |
| Notifications › **Write with AI** | Title and message in English and Tamil from a one-line brief |
| Approvals › **AI check** | Approve or reject a waiting change, with the risk and the reason |

**Demo mode (no API key):** every AI button still works, with answers made by simple rules from the same data (`src/api/aiDemo.js`) — e.g. it spots a phone number in an ad, compares the price with similar ads, flags "advance / UPI" in chats, reads KYC status, and the assistant answers questions about pending ads, a city's cars, dealers, reports and views. Each one is labelled **Demo answer** so it's never mistaken for Claude. Once a key is in `.env`, the real AI answers instead.

Phone numbers, emails and ID numbers are not sent to the AI. Every answer is a suggestion; the admin still decides. If a safety check declines a request, the API retries it on Anthropic's recommended fallback model (`fallbacks: "default"`).

For a production build, `npm run build` gives static files only; run `npm run ai` (port 8787) and route `/api/ai/*` to it.

**No bookings in the admin:** rent requests and site visits (and their licence / ID details) are between the buyer and the seller in the app; the admin doesn't show or manage them. Rental *ads* (cars, bikes and land for rent) are still in Listings.

## User plans (ZYN India)

Users pay ZYN through Razorpay, as in `lib/payments/plans.dart` and `ad_pricing.dart` (all prices are **placeholders**):

- **Subscription** to see sellers' numbers and call / WhatsApp: 1 month ₹99 · 3 months ₹249 · 12 months ₹799. Free users chat.
- **Ad posts:** free ads per category every 30 days (cars 1, bikes 2, phones 3, electronics 3, land 1), then a paid post (₹149 / ₹49 / ₹29 / ₹29 / ₹199).
- **Featured:** ₹99 for 7 days, starting when the admin approves the ad. Ad post + Featured are paid in one payment. Receipts start with `ZYN-`.

| Where | What it shows |
| --- | --- |
| **Users** | Plan column (“3 months · till …”, Expired, Free) and tabs On a plan / Plan expired / Free. In a user's details: subscription and end date, free ads left per category, Featured ads, payments (click for receipt). **Give plan** (1 / 3 / 12 months, free — kept as a ₹0 “given by admin” payment, added to any time left) and **End plan** |
| **Payments** › Users tab | Every user payment with Subscription / Ad post / Featured filters, same totals, search, date range, CSV and receipts as dealers (no GSTIN on user receipts) |
| **Settings › User pricing** | The three plan prices, free ads and post price per category, Featured price and days, “Hide sellers' numbers from free users”, Placeholder until confirmed |
| **Approvals** | User ads get the same tags as dealer ads: “Free ad”, “Paid ₹149”, “Featured ₹99 – starts on approval”, and the refund warning |
| **Dashboard** | Users on a plan, Premium dealers, and paid this month split into users and dealers |

Demo data (`addUserPayments` in `src/api/db.js`): the old subscriber switch became real 1 / 3 / 12-month plans, one plan already expired, a failed 3-month payment, a pending car ad paid as Ad post + Featured (after a declined card), and a running Featured phone ad. All TEST.

## Dealer payments (ZYN Business)

Dealers pay ZYN through Razorpay for their plan and for car ads on ZYN India — never for the cars (buyer ↔ dealer money stays outside the app). Rules, as in `zyn-business/lib/payments/ad_pricing.dart` and `plans.dart` (all prices are **placeholders**):

- **Free plan:** 3 free car ads every 30 days, then ₹149 per car.
- **Premium** (₹1,999 / 30 days): unlimited car ads + 5 free Featured cars every 30 days. Ad payments never turn Premium on.
- **Featured:** ₹99 for 7 days; **the 7 days start when the admin approves the car.** Car ad + Featured are paid in one payment.

| Where | What it shows |
| --- | --- |
| **Payments** (sidebar) | Every dealer payment: showroom, GSTIN, plan, amount (₹1,25,000 style), date, Paid / Failed, TEST badge. Totals (paid this month, failed). Filters: status, plan type (Premium / Car ad / Featured), date range; search by showroom or receipt no.; CSV. Click a row for the full receipt (receipt no., plan, amount, date, payment ID, order ID, valid till, failure reason, billed to showroom + GSTIN) |
| **Settings › Dealer pricing** | Free car ads per 30 days, price per car ad, Featured price and days, Premium price, free Featured for Premium; “Placeholder” until “Prices confirmed” is on. Doesn't change the app — the app and the ZYN server hold the real prices |
| **Approvals** | New dealer car ads tagged “Free ad”, “Paid ₹149” or “Premium”, plus “Featured ₹99 – starts on approval”. Approving starts the Featured days. Rejecting a paid ad warns “Paid ₹X – refund from the Razorpay dashboard” (no refund button yet) |
| **Dealers** › details | Plan (Free / Premium till date), free car ads left this month (or Unlimited), free Featured left (Premium), Featured cars running with end date, and their payments (click for receipt). Premium badge in the list |
| **Listings** | Yellow FEATURED badge with end date; “Featured first” sort |

Demo data (`addDealerPayments` in `src/api/db.js`): Prime Motors OMR on Premium, Chennai Car World on Free with its free ads used (paid ad + Featured, one failed try), Anna Nagar Self Drive with a running Featured car, a failed Premium payment for Salem Car Rentals. All are TEST payments — no live Razorpay key or server exists yet (orders, signature checks and webhooks need the ZYN server).

## Approvals

What users and dealers change that carries risk waits in **Approvals** (sidebar, with a count) until the admin approves it:

| Waits for approval | Goes through straight away |
| --- | --- |
| New ads (and rentals, dealer ads) | Chats, offers |
| Ad edits — price, title, description, photos, deposit | Favourites, saved searches |
| User profile changes — name, email, mobile number (the login) | |
| Dealer profile changes — business name, GSTIN, address, phone | Mark sold, delete own ad |
| KYC documents (PAN, Aadhaar, GST…) | Password, language, theme |

Each item shows **before → after**, who asked and when, and warnings: big price cuts, phone numbers in ad text, photos removed, deposit cut, a mobile number another account already logs in with (this one blocks Approve), a GSTIN whose PAN doesn't match the PAN on file. **Approve** applies the change (phone numbers in ad text are removed if that setting is on); **Reject** asks for a reason and changes nothing. **Approve all without warnings** clears the easy ones; **History** lists decisions. Settings › Ads & moderation has a switch per change type (e.g. let verified dealers' ad edits go live without approval).

New ads and KYC documents are read from their own records (pending ads, pending documents); ad edits and profile / dealer changes are stored in `requests` (`src/api/db.js`, demo ones included). **The phone app can't send these yet** — with no backend it saves everything on the phone. Once there is a backend, the app should create a request instead of changing the data, show "Under review" to the user, and the switches above decide which changes need one.

## Users and dealers

The app has two kinds of sellers, and the admin keeps them apart:

- **App users** sign up in the app with name, phone and password (only a hash is stored; the admin never sees it). They post ads as Individual, or Owner for land. A **subscription** lets them see sellers' phone numbers and call or WhatsApp; free users use chat. Plans are 1 / 3 / 12 months at placeholder prices (see User plans).
- **Dealers, agents and builders** can't sign up in the user app. The ZYN team adds them in Dealers and verifies them. A verified one shows **Verified dealer** on their ads, and buyers find them with dealer search. Dealers can also take exchange and arrange loans.

## Pages

| Page | What it does |
| --- | --- |
| Dashboard | Live / pending / sold ads, open reports, app users and subscribers, dealers to verify, value on sale, views; new ads per day, ads by category, top cities, admin activity |
| Listings | Tabs per category, search, status / sale-rent / negotiable / seller (individual, dealer, verified dealer) / city filters, sort, bulk approve / reject / hide, CSV export. Clicking an ad opens its details with the right fields per category (vehicle: make month, km, fuel, gears, exchange, loan…; phone/electronics: storage, RAM, condition, box & bill…; land: area, approval, facing, patta…), the seller's number (shown to subscribers only), edit title / price / negotiable / description, mark sold, delete |
| Phone numbers in ad text | Sellers sometimes type their number into the title or description to get around the subscription. Listings shows a warning with **Remove all**, a “Phone number in text” filter, a 📞 badge, and **Remove numbers** for selected ads; an ad's details highlight the number with a one-click remove, and editing warns too. Numbers become “[number removed]”. With Settings › “Remove phone numbers when approving” (on by default), approving an ad cleans it automatically. Catches 98400 12345, +91-98400-12345, 9.8.4.0.0…, and landlines like 044-2345 6789, without touching prices, years or km |
| Reports | Queue of “Report this ad” reports: dismiss, remove the ad, or block the seller (hides all their ads) |
| Users | App accounts: phone (login), password set or not, plan (see User plans), ads, reviews. Give / end plan, reset password (they set a new one at next login), block / unblock. **Add user** (name + mobile number, email, city, language) and **Edit** a user's mobile number: it must be a 10-digit Indian mobile (6–9 first; +91 / 0 are stripped) and can't belong to another user, since it is their login. A new user sets a password at first login; a changed number also replaces the number on their ads. “No mobile” tab lists users without a valid number |
| Dealers | Add / edit dealers, agents and builders (business name, contact person, phone, GSTIN, address, exchange, loans), verify / un-verify, block; see their reviews. Changes reach their ads. **Each dealer's ads:** the “N ads” button on a row (or Open in Listings in their details) opens Listings with only that dealer's ads and a status summary; clicking an ad in their details opens it straight away. Listings also has an “All dealers” dropdown to pick any dealer |
| Dealer ID proof & KYC | In a dealer's details: add PAN card, Aadhaar, Voter ID, Passport, Driving licence, GST certificate, Trade licence / Shop & Establishment, RERA registration or address proof, with the number, the name on it and a photo or PDF (max 5 MB). Numbers are format-checked: PAN shape and holder type, Aadhaar check digit, GSTIN check character and whether its PAN matches their PAN. **Only XXXX XXXX + last 4 digits of Aadhaar are kept.** Verify, reject (with a reason) or remove each document. KYC is complete with a verified PAN + owner ID + business proof; Verify dealer asks before verifying without it. Dealers list has a KYC column and a “KYC to check” tab, and the AI verification check reads document types and statuses (never numbers or files). Files stay in this browser (IndexedDB) until there is a backend |
| Reviews | Seller star ratings; hide abusive reviews |
| Chats | Buyer ↔ seller chats with offers; flags messages with scam words like “advance” or “UPI” |
| Catalog | Turn categories on/off, add/remove brands (with colour), body / item / land types, and cities |
| Notifications | Send an announcement to all users, subscribers, free users, dealers, or one city |
| Settings | Support contacts, default language (English / தமிழ்) and theme, auto-approve, limits, user pricing and dealer pricing (see above), feature switches (rent, EMI, title suggestions, dealer search, maps, near me, Tamil) |

Light / dark mode uses the app's colours (`ZColors` in `lib/theme.dart`).

**Works on phones and tablets:** below 900 px the sidebar becomes a ☰ menu; below 600 px every table turns into a list of cards (no sideways scrolling), stat cards go two per row, and drawers, pop-ups and the AI chat fill the screen. Checked at 320, 375, 768 and 1280 px wide.

## Data

The app has no backend yet, so the admin keeps its data in the browser (`localStorage`). Settings › Restore demo data starts over.

- `src/data/seed.json` — the app's 71 sample ads and its catalog, exported straight from the Dart code. After changing `lib/data/dummy_data.dart`, run this from the project root:
  ```bash
  flutter test tool/export_admin_seed_test.dart
  ```
- `src/api/db.js` — splits the sample sellers into app users and dealers, and builds subscriptions, reviews, reports and chats around the ads; loads / saves.
- `src/api/DataContext.jsx` — every admin action (approve, verify dealer, give subscription, block…). When the backend is ready, replace these with API calls; the field names match the app's `Car.toJson()`.

The login is front-end only. A real deployment needs admin login checked on the backend.

## Structure

```
server/
  ai.js        Claude calls for every AI feature (server only, holds the key)
  ai-server.js standalone AI server for production (`npm run ai`)
src/
  api/         db.js (seed + storage), DataContext.jsx (actions, demo login), ai.js (calls /api/ai, picks the data to send)
  components/  ai.jsx (AI button, card, useAi hook)
  components/  Layout (sidebar, top bar), ui (badges, drawer, modal, table cells)
  pages/       one file per page
  utils/       format.js — ₹ lakh/crore, Indian digit grouping, spec lines, phone / PAN / Aadhaar / GSTIN checks
  data/        seed.json
```
