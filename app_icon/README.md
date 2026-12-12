# Hanna Mobile POS — app icon

Hanna Software Series ka Mobile icon (HD, series ka andaaz): orange radial background (`#F07A24 → #3A1404`),
patli gold ring, gold "H" ke sutoon (metallic gradient, halka saya), beech mein smartphone (cream body, gehri screen
par gold signal). Har series app: apna rang + gold ring + gold H + beech mein product ka nishaan. Android adaptive
foreground mein ring + H 74% par (gol launcher par na kate).

- `hanna_mobile_icon.svg` — poora icon (master). `hanna_mobile_foreground.svg` — bina background (Android adaptive).
- `android/` — CI (`build.yml` › Set Android app icon) `android/app/src/main/res/` mein copy karta hai; adaptive background `#A9410A`.
- `ios/icon_<px>.png` — CI AppIcon.appiconset ki har PNG ko usi size se badalta hai (alpha nahi, background `#A9410A`).
- Windows: `../windows_assets/app_icon.ico` (16–256 px).
- App ke andar (About / License / Settings) wahi logo `lib/widgets/hanna_mobile_logo.dart` mein CustomPaint se.

Icon badalna ho to SVG badal kar ye PNG/ICO dobara banayein (rsvg-convert + ImageMagick).
