# CampusBite
**Predict Demand. Reduce Waste. Make Campus Food Affordable.**

CampusBite is a campus food-demand coordination platform. Students share meal intentions; restaurants see privacy-protected aggregated demand, publish affordable offers and manage reservations; administrators approve restaurants and monitor the platform.

## Included
- Flutter client source (Android/iOS/Web UI; run `flutter create .` once to generate platform folders if absent)
- FastAPI backend, MongoDB Atlas/local MongoDB support, JWT authentication
- Student, restaurant and admin roles
- Meal intentions, campus demand aggregation (minimum 5 distinct students)
- Restaurant onboarding and admin approval
- Offers and reservations
- Restaurant analytics and transparent baseline forecast
- Admin dashboard, approval and audit logs
- Health check, OpenAPI docs, tests and environment template

## Important deployment notes
This is a reconstructed, runnable starter release based on the available CampusBite project history, not a verified copy of the local `D:\\campusbite` folder. No real credentials, Swiggy credentials, deployed database or external service access are included. Run the checks below before submitting or deploying. Never commit `.env`.

## Backend setup (Windows PowerShell)
```powershell
cd backend
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
Copy-Item .env.example .env
# Edit .env: set MONGODB_URI and a long random JWT_SECRET. For local Chrome development set CORS_ORIGINS=* (development only).
uvicorn app.main:app --reload
```
Open http://127.0.0.1:8000/docs

For MongoDB Atlas, use the connection string from your own Atlas project and allow your current IP in Atlas Network Access. Do not paste credentials into source files.

## Create first administrator
Public registration cannot create administrators. After registering a normal account, use a trusted local database admin process to promote a user:
```javascript
// MongoDB shell (mongosh), select the configured database first:
db.users.updateOne({email:"your-admin-email@example.com"}, {$set:{role:"admin", is_active:true}})
```
Change the example email to your own account. Keep admin credentials private.

## Flutter setup
Install Flutter 3.35+ and Android Studio / Chrome.
```powershell
cd mobile
flutter create . --platforms=android,ios,web
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```
Android emulator:
```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```
For a physical phone, use your laptop's LAN IP instead of 127.0.0.1 and replace `CORS_ORIGINS=*` with the exact phone/browser origin before deployment. The wildcard is for local development only.

## Verification
```powershell
cd backend
pytest -q
python -m compileall app
```
```powershell
cd mobile
flutter analyze
flutter test
```
The included backend unit tests cover intention input validation. Full API integration tests require a running MongoDB instance. Run `flutter analyze` and `flutter test` on a machine with Flutter installed before release. This archive has not been run against your Atlas credentials or your local device; do not describe it as production-certified.

See `docs/FEATURE_MATRIX.md` for role capabilities and `docs/DEMO_SCRIPT.md` for a short judging walkthrough.

## Product integrity
- A meal intention is not an order.
- A reservation is not a Swiggy order.
- Waste reduction is not claimed unless actual prepared/sold quantities are recorded.
- Forecasts are a transparent baseline, not guaranteed predictions.
- Restaurant demand views suppress groups with fewer than five distinct students.
- Swiggy integration is not fabricated. Add it only after obtaining authorized API/MCP access.
