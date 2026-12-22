# Feature matrix

| Role | Capability | API |
|---|---|---|
| Student | Register, sign in, view profile | `/auth/register`, `/auth/login`, `/auth/me` |
| Student | Create/update, list and cancel meal intentions | `/intentions`, `/intentions/mine`, `/intentions/{id}` |
| Student | Browse active campus offers | `/offers` |
| Student | Reserve available offer quantity and view reservations | `/reservations`, `/reservations/mine` |
| Restaurant | Submit/view restaurant profile | `/restaurants`, `/restaurants/mine` |
| Restaurant | Publish and manage offers | `/offers`, `/offers/mine`, `/offers/{id}` |
| Restaurant | View reservations and mark fulfilment | `/reservations/restaurant`, `/reservations/{id}/status` |
| Restaurant | View analytics and baseline demand | `/analytics/restaurant`, `/analytics/forecast` |
| Admin | Dashboard, approve/reject restaurants, users and audit log | `/admin/*` |

A restaurant must be approved before publishing offers. Public registration cannot create an administrator. Promote the first admin through a trusted database administrator process as described in the README.
