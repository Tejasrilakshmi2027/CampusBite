# CampusBite Flutter client
The Flutter source is in `lib/main.dart`. Run `flutter create . --platforms=android,ios,web` once to generate native platform scaffolding, then `flutter pub get`.

Configure API endpoint:
- Chrome/local: `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1`
- Android emulator: `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`

The client includes role-aware navigation, login/registration, student intentions, offers and reservation views, restaurant onboarding and analytics views, and admin overview/approval list. Some operational actions are API-first and can be expanded into dedicated forms; see API docs for complete endpoint contracts.
