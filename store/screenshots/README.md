# Google Play screenshots

Eight phone screenshots, 1080x1920 (9:16), 24-bit PNG without alpha (Play
accepts 2-8, in 16:9 or 9:16). The test lays the app out at that size
whatever the phone's real screen is.

## How they are made

1. Put the demo photos in the demo flats (safe to run again):
   `dart run tool/seed_store_photos.dart <photos folder>`
2. Capture them from the real app on a phone, in profile mode (no DEBUG
   banner):
   `SHOTS_DIR=build/screenshots/store flutter drive --profile -d <device> --driver=test_driver/screenshots_driver.dart --target=integration_test/store_screenshots_test.dart --dart-define-from-file=env/dev.json`
3. Flatten the alpha channel: Play rejects 32-bit PNG screenshots.

All people and flats are fictional demo data.

## Photo credits

Every photo is CC0 or public domain, from Wikimedia Commons; no attribution
is required, listed here for the record.

| Used as | Source | License | Author |
|---|---|---|---|
| Cover of "Piso Lavapiés (demo)" | https://commons.wikimedia.org/wiki/File:Living_room_(Unsplash).jpg | CC0 | Jarosław Ceborski |
| Cover of "Verano en Cádiz (Ana)" | https://commons.wikimedia.org/wiki/File:C%C3%A1diz_3_2024.jpg | CC0 | Makoki20 |
| Breakdown "Gotea el grifo de la cocina" | https://commons.wikimedia.org/wiki/File:Water_running_from_kitchen_tap.jpg | CC0 | Fourteenzerozero |
| Breakdown "Lámpara del salón rota" | https://commons.wikimedia.org/wiki/File:Shattered_light_fixture_1.jpg | CC0 | W.carter |

The welcome illustration is the app's own asset.
