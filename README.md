# Micro-Commerce Monorepo

- Server: `server` (Django + DRF + JWT)
- Client: `client/micro_commerce` (Flutter)

## Prerequisites
- Python 3.10+
- Pip
- Flutter SDK (see https://docs.flutter.dev/get-started/install)

## Backend (Django)
```bash
cd /home/nnaji/Desktop/assessments/server
python3 -m venv .venv
source .venv/bin/activate
pip install -U pip
pip install django djangorestframework djangorestframework-simplejwt django-cors-headers
python manage.py migrate
python manage.py loaddata # optional if fixtures are available later
python manage.py seed_demo  # creates admin and sample products
python manage.py runserver 0.0.0.0:8000
```

Auth endpoints:
- POST `/api/auth/token/` { username, password }
- POST `/api/auth/token/refresh/` { refresh }
- POST `/api/auth/register/` { username, email, password }

API:
- Products: `/api/products/` (list/filter/paginate, admin CRUD)
- Cart: `/api/cart/` (auth CRUD)
- Orders: `/api/orders/`, `/api/orders/checkout/` (auth)

## Frontend (Flutter)
```bash
cd /home/nnaji/Desktop/assessments/client
flutter --version # ensure installed
flutter create micro_commerce --platforms=android,ios,linux,web --project-name micro_commerce
cd micro_commerce
flutter run -d chrome  # or a device
```

Configure base API URL in the Flutter client to `http://localhost:8000/` (or your host).

## Tests
```bash
cd /home/nnaji/Desktop/assessments/server
source .venv/bin/activate
python manage.py test
```

## Notes
- Use Django admin at `/admin/` (admin/adminpass if seeded as login creds).
- SQLite by default; swap to Postgres in `core/settings.py` as needed.
