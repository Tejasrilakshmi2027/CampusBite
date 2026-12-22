# API reference
Base path: `/api/v1`. Protected routes use `Authorization: Bearer <token>`.

| Method | Path | Role | Purpose |
|---|---|---|---|
| POST | `/auth/register` | public | student/restaurant registration |
| POST | `/auth/login` | public | obtain JWT |
| GET | `/auth/me` | any | current profile |
| POST | `/intentions` | student | create/update intention |
| GET | `/intentions/mine` | student | own intentions |
| DELETE | `/intentions/{id}` | student | cancel intention |
| GET | `/intentions/campus-demand` | authenticated | privacy-filtered campus demand |
| POST | `/restaurants` | restaurant | submit profile |
| GET | `/restaurants/mine` | restaurant | own profile |
| GET | `/restaurants` | authenticated | approved campus restaurants |
| POST | `/offers` | approved restaurant | publish offer |
| GET | `/offers` | authenticated | campus offers |
| GET | `/offers/mine` | restaurant | own offers |
| POST | `/reservations` | student | reserve offer quantity |
| GET | `/reservations/mine` | student | own reservations |
| GET | `/reservations/restaurant` | restaurant | restaurant bookings |
| GET | `/analytics/restaurant` | restaurant | restaurant metrics |
| GET | `/analytics/forecast` | restaurant | baseline demand estimate |
| GET | `/admin/dashboard` | admin | platform counts |
| GET | `/admin/restaurants/pending` | admin | pending profiles |
| PATCH | `/admin/restaurants/{id}/decision` | admin | approve/reject/suspend |
| GET | `/admin/audit-logs` | admin | audit events |
