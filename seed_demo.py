from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from shop.models import Product

class Command(BaseCommand):
    help = "Seed demo data: admin user and sample products"

    def handle(self, *args, **options):
        User = get_user_model()
        if not User.objects.filter(username="admin").exists():
            User.objects.create_superuser("admin", "admin@example.com", "adminpass")
            self.stdout.write(self.style.SUCCESS("Created admin user (admin/adminpass)"))
        else:
            self.stdout.write("Admin user already exists.")

        products = [
            {"name": "Laptop", "price_cents": 99900, "inventory": 10, "is_active": True},
            {"name": "Phone", "price_cents": 49900, "inventory": 20, "is_active": True},
            {"name": "Headphones", "price_cents": 9900, "inventory": 50, "is_active": True},
        ]
        for prod in products:
            obj, created = Product.objects.get_or_create(name=prod["name"], defaults=prod)
            if created:
                self.stdout.write(self.style.SUCCESS(f"Created product: {prod['name']}"))
            else:
                self.stdout.write(f"Product already exists: {prod['name']}")