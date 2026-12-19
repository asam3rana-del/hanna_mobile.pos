# Hanna Mobile POS

Mobile shop ka executive POS: Android + Windows. Hanna Software Series ki **alag app** (Hanna Cloth POS ke base par),
apna naam, icon (orange), App ID `com.hannasolutions.mobile`, license key aur PC data folder. Baqi series wali har
cheez shamil: login / users / roles, cloud sync (Firestore), encrypted backup, Bluetooth / USB printer, WhatsApp bill,
udhaar (customers / suppliers), day book, cash register, reports, license.

## Mobile shop modules
- **Mobile Stock / IMEI:** har mobile ek alag item — barcode = IMEI 1. Naya / purana, PTA / non-PTA, warranty din,
  IMEI 2, bechne wale ka naam / mobile no / CNIC. Search IMEI (sirf aakhri hindse bhi), model, rang, seller.
- **Buy Mobile:** asal Purchase bill — dealer se naye (ek model, kai IMEI scan) ya customer se purana. Supplier ka
  khata (udhaar), stock, cash-out, Day Book sab Purchase ke raste se. Duplicate IMEI (jo stock mein ho) rok diya jata hai.
- **Sale:** wahi Sale screen — IMEI scan = mobile bill mein. Mobile detail se "Sell" par IMEI pehle se chuna hua.
- **IMEI history:** kab kis se khareeda, kab kis ko becha (wapsi samet), warranty kab tak.
- **Repairing:** job card (customer, device, IMEI, kharabi, saath chhori cheezein, technician, andaza, advance, wada),
  Pending → Ready → Deliver / bina theek kiye wapas / cancel. Job slip aur delivery slip (PDF, WhatsApp). "Ready" par
  customer ko WhatsApp. Advance / wusooli = Cash IN (Repair Income), parts = expense (Repair Parts).
- **JazzCash / Easypaisa / Load / Bank:** rozana entries (cash aaya / gaya) + commission (income). Sab Cash Book mein.
- **Dashboard:** aaj ki sale, stock mein mobiles, khule repairs, aaj bike mobile, commission; Repair Board; Mobile Shop
  Control grid. Roz subah notification: tayyar / late repairing jobs.

## Data kahan hai (sync + backup ke saath)
- Mobile = product: `searchTag` mein `mob|brand|model|storage|color|imei2|condition|pta|warrantyDays|seller|cnic|phone|notes`
  (`lib/models/mobile.dart`, `lib/db/mobile_repository.dart`).
- Repair job = `app_settings` row `repair:<device>-<millis>` (JSON) — sync whitelist mein prefix se (`lib/models/repair.dart`,
  `lib/db/repair_repository.dart`, `SyncQueueHelper.isSyncedAppSettingKey`).
- JazzCash / Load = `cash_transactions` (`lib/db/wallet_repository.dart`).
- Is liye **koi naya table, migration ya Firestore rule nahi** — maujooda live rules par hi sync hota hai.
  (Note: `firestore.device-roles.rules` mein cashier device `app_settings` nahi likh sakta — wo rules lagayein to
  repairing jobs admin / manager device se banayein.)

License (offline, device-bound, Ed25519 + 7 din trial): `docs/LICENSE_GUIDE.md`. Is app ki **apni** key hai (prefix `HCL1`),
Shoe / Bakery / Cloth wali key yahan nahi chalti. Private key `hanna_mobile_license_private.key` repo mein kabhi na daalein.

## Design — "Sunset Orange & Gold" (HD premium)
- Gehre espresso-orange surfaces + orange accent (light `#D35F12`, dark `#FF9447`), zari gold, dark mode default.
- Rang ek jagah: `lib/theme/theme_manager.dart` (`AppPalette` light/dark, `heroTop/heroBottom`, `gold`, `onAccent`).
  Component theme: `lib/theme/app_theme.dart`.
- Premium parts: `lib/widgets/mobile_premium.dart` (hero, pills, KPI tiles), `premium_header.dart`, logo + `MobileMark`
  `hanna_mobile_logo.dart`.
- App icon (HD, series ka andaaz: orange + gold ring + gold H + smartphone): `app_icon/` (SVG master + Android / iOS PNG)
  aur `windows_assets/app_icon.ico`.

## Live update (app ke andar) aur license key (Actions se) — series ki baqi apps jaisa
- App har 6 ghante `hanna-updates/hanna-mobile.json` dekhti hai; naya build ho to APK / PC Setup khud download aur
  install. Settings › About › Check for update. Bhejne ka tareeqa: `docs/UPDATES.md` (Build › Run workflow ›
  `publish_update`, secret `UPDATES_TOKEN`).
- License key phone se: Actions › **License key** › Run workflow (secret `HANNA_LICENSE_PRIVATE_KEY`) — `docs/LICENSE_GUIDE.md`.
- CI artifacts 3 din baad khud mit jate hain.

## Folder structure
- `lib/` — app (screens, db, sync, backup, services, models, utils, widgets, theme, license, desktop)
- `test/` — Dart tests (`flutter test`)
- `firebase/` — Firestore rules / indexes (cloud sync) + `rules-tests/`
- `tools/` — `android_fix.sh` (CI: Android native hissa, signing), `license/` (license key generator), `import_zip.sh`,
  `check_root.sh`, `make_legacy_fixtures.py`, privacy / rules deploy scripts
- `docs/` — license, setup, cloud sync, device roles, backup, expiry, app rules
- `web_public/` — privacy policy page
- `.github/workflows/` — `build.yml` (analyze + test, Android APK/AAB, iOS, Windows exe), `import-zip.yml`, `firebase-rules-test.yml`

`android/`, `ios/`, `windows/` repo mein nahi; CI `flutter create` se banata hai.

## Build (GitHub Actions)
- **Build** workflow: Actions › Build › Run workflow (aur `main` par push). Pehle Analyze + Test, phir Android / iOS / Windows.
- Flutter version `build.yml` ke `FLUTTER_VERSION` mein (abhi 3.47.x).
- Android secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD` (alias `ahkey`) — inhi se update hoti rehti hai.
- `pubspec.lock` repo mein hai; CI lock check karta hai.

## Windows (PC)
- Artifact: `HannaMobilePOS-Setup.exe` (installer) aur `Hanna-Mobile-POS-windows.zip` (portable).
- VC++ runtime bundle, Windows 10/11 64-bit, admin ki zaroorat nahi, ek waqt mein ek hi app (DB mehfooz).
- Data `%APPDATA%\Hanna Solutions\Hanna Mobile POS` — uninstall / update par nahi mitta; naam **kabhi na badlein**.
- PC par: sidebar menu, text size (Ctrl + / −), shortcuts (F1). Bluetooth printer / notifications / background sync nahi.

## Code zip se update
Zip mein ek wrapper folder; repo root par `.zip` daalein to `import-zip.yml` unzip karke files add / overwrite karta hai
(`.github/` ko haath nahi lagata). Phir Build chalayein.

## Checks
`flutter analyze && flutter test`, aur `bash tools/check_root.sh`.
