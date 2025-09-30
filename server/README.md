Micro-Commerce Backend (Django + DRF)

Setup

1. Create venv and install deps
```bash
cd /home/nnaji/Desktop/assessments/server
python3 -m venv .venv
source .venv/bin/activate
pip install -U pip
pip install django djangorestframework djangorestframework-simplejwt
```

2. Run migrations
```bash
python manage.py migrate
```

You can create an account via `POST /api/auth/register/` or from Django Admin at `/admin/` if you have an admin user.

3. Run server
```bash
python manage.py runserver 0.0.0.0:8000
```

Auth

- Obtain token: POST `/api/auth/token/` { "username", "password" }
- Refresh token: POST `/api/auth/token/refresh/` { "refresh" }
- Use header: `Authorization: Bearer <access>`

Products

- List: GET `/api/products/?q=search&active=true&page=1`
- Retrieve: GET `/api/products/{id}/`
- Create/Update/Delete: Admin only

Cart

- List my cart: GET `/api/cart/` (auth)
- Add item: POST `/api/cart/` { "product": id, "quantity": n }
- Update quantity: PATCH `/api/cart/{id}/` { "quantity": n }
- Remove: DELETE `/api/cart/{id}/`

Orders

- My orders: GET `/api/orders/` (auth)
- Checkout: POST `/api/orders/checkout/` (auth) → creates order, deducts inventory, clears cart

Testing

```bash
python manage.py test
```

Seed Data (quick manual)

Use Django admin at `/admin/` to create products or add a script later.

Notes

- SQLite for simplicity. Swap to Postgres by editing `DATABASES` in `core/settings.py`.
- Server-side validation and error messages included.

