# ZYN India – Play Store submission kit

Everything needed to publish `com.zynindia.app`. Items marked **[YOU]** need a decision, account or secret only you can provide.

---

## 0. Must be done before production (blockers)

| # | Item | Status |
|---|---|---|
| 1 | **Server / backend**: ads, users, chats, reports and payment checks are only on each phone today. Buyers never see other users' ads. | ❌ **[YOU]** pick the stack (see §7) |
| 2 | **Payments policy**: subscription (see numbers) and Featured ads are digital features sold inside the app. Confirm with the current Google Play Payments policy whether Play Billing (or User Choice Billing in India) is needed instead of Razorpay-only. | ❌ **[YOU]** confirm |
| 3 | Upload keystore + `android/key.properties` | ❌ **[YOU]** (§1) |
| 4 | Host the legal pages in `release/legal-site/` and fill the `[…]` placeholders | ❌ **[YOU]** (§2) |
| 5 | `release/release.json` filled in | ❌ **[YOU]** (§3) |

Until 1 and 2 are done, publish only to **Internal testing** or **Closed testing**, not Production.

---

## 1. Upload keystore [YOU]

Run once from the project folder. It asks for a password: choose a strong one and store it in a password manager. **Losing it means you can't update the app** (Play App Signing lets Google reset the upload key, but it takes days).

```powershell
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (git-ignored):

```
storePassword=YOUR_PASSWORD
keyPassword=YOUR_PASSWORD
keyAlias=upload
storeFile=../upload-keystore.jks
```

Back up `upload-keystore.jks` and the password somewhere safe outside this folder.

## 2. Legal web pages [YOU]

`release/legal-site/` has `index.html`, `privacy.html`, `terms.html` and `delete-account.html` (each self-contained).

1. Replace every orange `[…]` placeholder: date, Grievance Officer name and email, registered address, court city, refund policy, service providers.
2. **Have a lawyer review them.** They are drafts written for the server-backed version of the app (data stored on ZYN's servers, deleted within 30 days).
3. Host them on a public HTTPS site: your domain, GitHub Pages, Firebase Hosting or Netlify all work. They are plain static files.

## 3. Build settings [YOU]

```powershell
Copy-Item release/release.example.json release/release.json
```

Fill in `release/release.json` (git-ignored): live Razorpay Key ID, the 3 page URLs, Grievance Officer name and email, company address. Then build:

```powershell
powershell -ExecutionPolicy Bypass -File release/build_release.ps1
```

It refuses to build while anything says `REPLACE` or the keystore is missing, runs analyze + tests, and writes `build/app/outputs/bundle/release/app-release.aab`. Keep `build/symbols/` to read crash reports.

Before each new upload, raise `version:` in `pubspec.yaml` (e.g. `1.0.1+2`; the number after `+` must always go up).

## 4. Play Console – App content answers

### Privacy policy
Your hosted `privacy.html` URL.

### App access
Login is required → provide a reviewer test account (mobile + password) under **App access**. Create it on the release build.

### Ads
"No, my app does not contain ads" (ZYN's Featured listings are not third-party ads).

### Content rating (IARC questionnaire)
- Category: **"All other app types"** (shopping / marketplace).
- Users can interact / exchange content: **Yes** (chat, ads).
- Shares user location with other users: **Yes**, approximate area only.
- Digital purchases: **Yes**.
- Violence, sexual content, gambling, drugs: **No**.

Expected rating: around 12+/Teen because of user interaction. That is fine.

### Target audience
**18 and over only.** Not designed for children.

### Data safety form

| Data type | Collected | Shared | Purpose | Optional? |
|---|---|---|---|---|
| Name | Yes | No (shown to users in-app is not "sharing") | Account management, app functionality | Required |
| Phone number | Yes | No | Account management, app functionality | Required |
| Email address | Yes | No | Account management | Optional |
| Approximate location | Yes | No | App functionality (nearby ads) | Optional |
| Precise location | Yes (GPS "Use current location") | No | App functionality | Optional |
| Photos | Yes (ad and profile photos) | No | App functionality | Required for ads |
| Other user-generated content (ads, reviews) | Yes | No | App functionality | Required |
| In-app messages (chats) | Yes | No | App functionality | Optional |
| Purchase history | Yes | **Yes – Razorpay** (payment processing) | App functionality | Optional |
| Financial info (card / UPI) | Collected by Razorpay SDK | Yes – Razorpay | Payments, fraud prevention | Optional |
| Device or other IDs | Yes (Razorpay SDK) | Yes – Razorpay | Fraud prevention | Required for payment |
| Crash logs / diagnostics | Only if you add crash reporting | – | – | – |

- Data encrypted in transit: **Yes** (once the server uses HTTPS).
- Users can request deletion: **Yes**, give the `delete-account.html` URL.

Note: the Razorpay SDK adds the `NFC` and `READ_BASIC_PHONE_STATE` permissions to the app. They are declared by the SDK; mention payments if Google asks.

### Government apps / Financial features / Health
Not a government app. Financial features: **none** (no loans, no investment; the EMI calculator is only a calculator). Not a health app.

## 5. Store listing (draft)

**App name (30):** `ZYN India: Buy & Sell Used`

**Short description (80):**
`Buy, sell & rent used cars, bikes, phones, electronics and land near you.`

**Full description:**

```
ZYN India is the simple way to buy, sell and rent used cars, bikes, mobile phones, electronics and land in your city.

SELL IN MINUTES
• Post an ad with photos in 4 easy steps
• Smart title suggestions and a fair price estimate
• Every ad is checked by the ZYN team before it goes live

FIND THE RIGHT DEAL
• Search by brand, model, budget, year, km, fuel and more
• See ads near you with distance and map view
• Save searches, compare up to 3 items, shortlist favourites
• EMI calculator for cars, bikes and land

RENT, TOO
• Self-drive cars and bikes by the day or month
• Land for monthly or yearly rent

CHAT AND MEET SAFELY
• Chat with sellers without sharing your number
• Book test drives and site visits
• Report ads and block users in one tap
• Safety tips and document checklists

SUBSCRIBE TO CALL SELLERS
See sellers' phone numbers and WhatsApp them directly.

Available in English and தமிழ்.
```

**Category:** Auto & Vehicles (or Shopping). **Contact email:** a support address [YOU]. **Website:** your legal site.

**Graphics needed [YOU]:** 512×512 icon (from `assets/`), 1024×500 feature graphic, at least 2 phone screenshots (1080×1920 recommended; 4–8 is better: Home, category page, ad detail, sell form, chat, subscription).

## 6. Developer account [YOU]

- Register as an **Organization** (Zynora Technology Private Limited). Needs a D-U-N-S number, which is free but takes a few days to issue.
- A *personal* account created after Nov 2023 must run a closed test with at least 12 testers for 14 days before Production.
- Turn on **Play App Signing** (default) when uploading the first `.aab`.
- Razorpay dashboard: add the new package name `com.zynindia.app` and complete KYC for live keys.

## 7. Server: what it must do (needs your decision)

Recommended fastest path: **Firebase** (Phone OTP Auth, Firestore, Storage, Cloud Messaging, Cloud Functions). A custom Node/Postgres server also works.

Minimum for launch:
1. Phone OTP login (replaces the on-phone password).
2. Ads: create, edit, review queue, search, photos in cloud storage.
3. Admin panel (`admin/`) reads and writes the same database instead of browser storage.
4. Chats + push notifications.
5. Reports and blocks go to the admin moderation queue.
6. Razorpay: create orders and verify signatures on the server (endpoints described in `lib/payments/payment_backend.dart`), plus webhook.
7. Account deletion deletes server data too (the app today only deletes phone data).

## 8. Final pre-launch test on a real phone

Login, post ad (with 10+ photos), edit ad, approve from admin, chat, Razorpay **test** payment, subscription, Featured, report/block, delete account, Tamil language, dark mode, Android 14 and 15.
