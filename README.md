# Hanna Mobile POS

Mobile shop software by **Hanna Solutions** (Bhikhi, Sheikhupura). Flutter app for **Android** and **Windows PC**, works fully offline (local SQLite).

## Modules
- **Mobile Stock (IMEI)** – new phones from supplier, used phones from customers (name, CNIC, mobile no), IMEI 1/2, duplicate-IMEI check, full IMEI history (bought/sold/repaired)
- **Accessories** – chargers, covers, handsfree etc. with barcode, stock and low-stock warning
- **Nayi Sale** – scan/type IMEI or barcode, editable rate, warranty days per phone, discount, partial payment, 80mm thermal receipt
- **Sales History** – search by bill no, customer or IMEI; reprint; cancel/return bill (stock goes back)
- **Repairing** – job cards (pending → ready → delivered), technician, estimate, advance, parts cost, job slip and delivery slip
- **JazzCash / Easypaisa / Load / Bank / Kharcha** – daily entries with commission
- **Reports** – today / yesterday / month / custom: sale profit, repair profit, commission, expenses, net profit, stock value, top models, per-technician
- **Settings** – shop name/address/phone on receipt, default warranty, backup & restore

Installments (qist) are not included on purpose — that is the separate **Hanna Installment** product.

## Build
GitHub Actions (`.github/workflows/build.yml`) builds on every push:
- `HannaMobilePOS-android` → `app-release.apk` (app ID `com.hannasolutions.mobile`)
- `HannaMobilePOS-windows` → the Release folder (run `hanna_mobile.exe`; copy the whole folder to the shop PC)

The `android/` and `windows/` folders are generated in CI by `flutter create`, so the repo only needs `lib/`, `pubspec.yaml` and the workflow. To customise them (icon, signing), run the same `flutter create` command locally once and commit the folders.
