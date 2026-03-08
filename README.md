RecordLife - Flutter starter

This scaffold creates a minimal Flutter app named RecordLife with:
- Drift local database (schema in lib/db/app_db.dart)
- Riverpod providers (lib/providers.dart)
- Basic screens: Home and Add Transaction
- Simple balance chart using fl_chart

[![CI](https://github.com/tomchiang01/record_life/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/tomchiang01/record_life/actions/workflows/ci.yml)

Next steps:
1. Run `flutter pub get`
2. Generate Drift code: `flutter pub run build_runner build`
3. Run on a device: `flutter run`
