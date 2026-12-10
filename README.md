# ZYN India — Buy & Sell Cars, Bikes, Phones, Electronics and Land

OLX-style Flutter app for buying and selling used cars, bikes, mobile phones, electronics, and land and plots. There is **no backend yet**: everything is saved on the device (`shared_preferences`), and every button does something real on the phone.

## Run

```bash
flutter pub get
flutter run
```

## What works

- **Categories:** Home has Cars / Bikes / Phones / Electronics / Properties tiles. Brands, types, the feed, "near you", the sell banner and search filters all follow it. A bike has its own brands (Royal Enfield, Bajaj, TVS…), types (Commuter, Sports, Cruiser, Adventure, Scooter), Geared / Gearless instead of Manual / Automatic, engine cc, "test ride", and its own price estimate.
- **Coloured icons:** each decorative icon has a colour that suits it (`tintOr` and the map at the end of `lib/theme.dart`): red location pins, hearts and delete; green calls, offers and verified; blue chats, maps and language; orange calendars, fuel and test drives; amber notifications and stars; purple price insights and km; indigo compare, filters and saved searches; pink photos; teal people and homes. The selected bottom-nav tab takes its icon's colour. Icons on filled buttons stay white, and back / close / chevron icons stay neutral.
- **Category tiles:** Home shows an OLX-style product cut-out for each category on a light grey rounded box (`assets/categories/`): red hatchback, red sports bike, fridge and phone from Pixabay (free licence), and the house from Microsoft Fluent Emoji (MIT). They are trimmed and centred at 512 px and bundled, so they show offline. The selected category gets a teal border.
- **Category pages:** every tile on Home (Cars, Bikes, Phones, Electronics, Properties) opens its own full page (`lib/screens/category_screen.dart`), in this order: Filters · Sort (pinned at the top), a banner with For sale / For rent counts, Buy a car / Rent a car, Browse by brand (the 8 busiest brands with ads, See all for the rest), Cars near you (only with GPS on), Recently viewed (only after viewing a car), Car tools (EMI calculator, sell, price estimate, compare, test drives, saved searches, buying checklist) and All cars. Words and options follow the category (`_wordsFor` in that file): phones and electronics are sale-only, with no rent, EMI or test drive; bikes say test ride; Properties show land types instead of brands, Rent land, site visits and a land loan EMI.
- **Phones:** storage, RAM, condition (New sealed / Like new / Good / Fair), battery health, box & bill, and warranty left. There are storage and condition filters and a phone price estimate. Phones have no km, fuel, gears, insurance, EMI or test drive. The listing model is still called `Car`, with `type` (`ListingType`) saying which category it is.
- **Electronics:** laptops, TVs, cameras, headphones, gaming consoles, smartwatches and speakers. They share the phone fields (condition, box, bill, warranty, called "gadgets" in code). Extra fields depend on the item type (`needsStorage` / `needsRam` / `needsScreen` / `needsBattery` in `lib/data/dummy_data.dart`): a laptop gets screen size, RAM and storage, a TV gets screen size, and a camera gets neither.
- **Properties (land & plots):** residential, commercial, agricultural and farm land. There is no brand, model, year or km. Instead an ad has the plot area (entered in sq ft, cents, grounds or acres and stored as sq ft), approval (DTCP / CMDA / Panchayat / not approved), facing, road width, corner plot, patta / chitta and gated community, and it is "listed by" Owner, Agent or Builder. Cards show "1,200 sq ft • DTCP approved". The detail page shows ₹ per sq ft, a **Book a site visit** slot (stored with test drives) and a land loan EMI. Filters add approval and facing, the budget slider goes up to ₹5 Cr, and results can be sorted by price per sq ft. The price estimate is area × ₹ per sq ft of similar plots in the same city, or a typical rate for the land type.
- **Profile:** name, phone, email, photo. No OTP, because there is no server to verify against.
- **Sell:** 4-step form with real camera / gallery photos, cover photo, registration, colour, insurance, Individual/Dealer, and a suggested price. You can edit an ad and mark it as sold.
- **No phone numbers in ad text:** Sell won't post an ad whose title or description has a phone number (98400 12345, +91-98400-12345, 9.8.4.0.0…, landlines like 044-2345 6789) and says which number to remove, because only subscribers may see sellers' numbers (`lib/utils/phone_text.dart`; the admin panel uses the same pattern). Prices, years, km, registrations and survey numbers aren't caught.
- **Ad title suggestions:** the ✨ Suggest button next to Ad title builds 3 ready titles (max 70 characters) from the details already filled in — brand, model, year, fuel, gears, owners, km; storage, condition, battery, box & bill; or area, approval, land type, facing and road for land, plus rent and locality (`lib/utils/ad_title.dart`). Tapping one fills the title, which stays editable; typing your own still works. It runs on the phone with no AI service. A real AI model can replace it once there is a backend to keep the API key off the phone.
- **Brand → model → variant:** in Sell and the price estimator, picking a brand lists its models and picking a model lists its variants (`lib/data/catalog.dart`: popular Indian-market cars, bikes, phones and electronics). Changing the brand clears the model and variant. "Other (type it)" switches to a text box for anything not listed, with a list button to go back. Older ads with a model not in the list open in the text box.
- **Drafts:** closing an unfinished new ad (or the app going to the background) saves it as a draft (`AppState.sellDraft`, with its photos). Opening Sell again restores it, with a "Start over" button. My Ads shows a "Continue your draft" card. Posting the ad clears the draft.
- **Buy:** search, filters, sort, favourites, recently viewed, compare up to 3 cars, EMI calculator.
- **Contact:** call (opens the dialer), WhatsApp, share the ad, make an offer, book a test drive.
- **Maps (OpenStreetMap):** each ad shows its approximate area on a map, never an exact address. Search results have a Map view with price pins. Coordinates come from a small table of cities and localities (`lib/data/locations.dart`). An unknown locality falls back to the city centre.
- **Near me (GPS):** "Use current location" in the city picker picks the nearest city. Ads then show how far away they are, there is a "Cars near you" section on Home, and a "Distance: Nearest first" sort.
- **Dealer search:** search also matches the seller / dealer name. Typing part of it (e.g. "prime") lists matching dealers with their ad count; tapping one opens their profile with all their ads. Pressing search shows their ads in results too.
- **Rent by brand:** results for a brand (or any search) show All · For sale · For rent chips with counts when there are rentals, so e.g. Maruti Suzuki's rental cars can be seen on their own. Brand tiles on the category pages also show "N for rent".
- **Rent:** cars and bikes can be rented out per day or month, land rented per month or year (`rentPeriodsFor` in `lib/data/dummy_data.dart`; phones and electronics are sale-only). An ad stores `rentPeriod` and an optional security `deposit`. Prices read "₹ 1,800 / day" (`priceText` in `lib/utils/format.dart`), cards get a FOR RENT tag, Home has a "For rent" / "Land for rent" row, and filters have Buy or rent. Rentals get no EMI or price suggestion and are left out of price estimates. The 7 sample rentals reuse the photos of a sale ad of the same model.
- **Location range:** Filters › Location picks the centre (My location = GPS or your city, or any city / locality from the ads, with search) and a range slider (2, 5, 10, 25, 50, 100, 200 km or Anywhere). Only ads whose area is inside that range are shown (`CarFilter.nearPlace` / `radiusKm`). Distances are straight-line from approximate area centres (`lib/data/locations.dart`), so an ad in an unknown locality counts from its city centre.
- **Saved searches:** save any search or filter from the bookmark icon on results. Account › Saved searches shows how many ads match and how many are new since you last looked.
- **Offline photos:** online car photos are cached on the phone after the first load (`DiskCachedImage` in `lib/services/photo_store_io.dart`).
- **Tamil / English:** switch from the onboarding screen, Account, or Settings. All text goes through `tr('English text')` (`lib/l10n/tr.dart`). Tamil strings are in `lib/l10n/ta.dart`, keyed by the English text; a missing key falls back to English. Place names and car models stay in English.
- **Trust:** seller profiles with reviews and star ratings. Report an ad or block a seller and they are hidden from your feed.
- **Help & Safety:** documents checklist (saved), safety tips, FAQs.
- **Dark mode:** the app opens in Light by default. Settings › Appearance has Light / Dark / System (follows the phone). `ZColors` in `lib/theme.dart` are getters that switch with `ZColors.dark`: `primary` is the text colour, `accent` / `onAccent` are for selected tiles and filled buttons, `surface` is the page and card background, and `brand` stays dark teal in both themes for banners. The splash screen keeps its light design.
- **Settings:** theme, show/hide your phone number, blocked users, clear history, delete all data.
- **Notifications:** created by real events (ad posted, edited, sold, test drive booked).

## Limits without a backend

- **Brand logos:** the Browse by brand circles show each brand's logo on white (`lib/data/brand_logos.dart`, bundled in `assets/logos/`: 960 px Wikimedia Commons renders trimmed to the mark and saved at 384 px, so they are sharp and work offline; public domain or CC BY / CC BY-SA, credited in Photo credits). Jawa and boAt have no logo on Commons, so they keep a product photo or initials. Logos are trademarks of their owners and are only used to name the brand.
- **Sample listings:** the 18 cars, 14 bikes, 12 phones, 11 electronics items, 9 land plots and 7 rentals from other sellers are sample data (`lib/data/dummy_data.dart`) so the marketplace isn't empty. They have no phone numbers. Their photos are real photos of the same model and generation (for land: the same kind of land in the same region, not the exact plot) from Wikimedia Commons (`lib/data/stock_photos.dart`), loaded online. The photographer and licence are shown on each photo and in Help & Safety › Photo credits. Without internet a placeholder shows instead.
- **Chat and test drives:** your messages and requests are saved on your phone, but nobody else receives them.
- **Your ads:** only visible on your own phone.

## Structure

```
lib/
  data/        brands, cities, sample listings
  models/      Car, CarFilter, Conversation, profile / bookings / reviews / notifications
  services/    photos (camera, gallery, storage), launcher (call, maps, share, WhatsApp)
  state/       AppState: all data + saving to the device
  utils/       formatting, EMI, price estimator
  l10n/        tr() and Tamil translations
  screens/     one file per screen
  widgets/     cards, car photos, shared widgets
tool/          launcher icon generator
```

## App icon

```bash
flutter test tool/generate_icon_test.dart
dart run flutter_launcher_icons
```

## Admin panel

`admin/` is a React + JavaScript (Vite) web admin for this app: listings for all five categories, approvals, reports, users, dealers and their KYC, user plans and ZYN Business dealer payments, reviews, chats, catalog, notifications and settings (no bookings). See `admin/README.md`.

```bash
cd admin
npm install
npm run dev
```
