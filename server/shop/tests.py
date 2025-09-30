from django.contrib.auth.models import User
from rest_framework.test import APITestCase
from rest_framework import status

from .models import Product


class ShopAPITests(APITestCase):
    def setUp(self):
        self.user = User.objects.create_user(username="u", password="p12345678")
        self.admin = User.objects.create_superuser(username="admin", password="adminpass")
        self.product = Product.objects.create(name="Test", price_cents=1000, inventory=5)

    def auth(self):
        resp = self.client.post("/api/auth/token/", {"username": "u", "password": "p12345678"}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        token = resp.data['access']
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")

    def test_products_list(self):
        resp = self.client.get("/api/products/")
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(resp.data['count'], 1)

    def test_cart_add_and_checkout(self):
        self.auth()
        resp = self.client.post("/api/cart/", {"product": self.product.id, "quantity": 2}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        resp = self.client.post("/api/orders/checkout/")
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        self.product.refresh_from_db()
        self.assertEqual(self.product.inventory, 3)

    def test_prevent_out_of_stock(self):
        self.auth()
        resp = self.client.post("/api/cart/", {"product": self.product.id, "quantity": 10}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        resp = self.client.post("/api/orders/checkout/")
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_admin_can_create_product(self):
        resp = self.client.post("/api/auth/token/", {"username": "admin", "password": "adminpass"}, format='json')
        token = resp.data['access']
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")
        resp = self.client.post("/api/products/", {"name": "New", "price_cents": 500, "inventory": 1}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)

    def test_register_then_login(self):
        resp = self.client.post("/api/auth/register/", {"username": "newuser", "email": "n@e.com", "password": "strongpass"}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        resp = self.client.post("/api/auth/token/", {"username": "newuser", "password": "strongpass"}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

    def test_patch_cart_item_to_zero_deletes(self):
        self.auth()
        # add one item
        resp = self.client.post("/api/cart/", {"product": self.product.id, "quantity": 1}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        cart_item_id = resp.data['id']
        # set quantity to zero
        resp = self.client.patch(f"/api/cart/{cart_item_id}/", {"quantity": 0}, format='json')
        self.assertEqual(resp.status_code, status.HTTP_204_NO_CONTENT)
        # ensure empty cart
        resp = self.client.get("/api/cart/")
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        data = resp.data
        if isinstance(data, list):
            self.assertEqual(len(data), 0)
        else:
            self.assertEqual(data.get('count', 0), 0)

# Create your tests here.
