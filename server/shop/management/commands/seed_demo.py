from django.core.management.base import BaseCommand
from django.contrib.auth.models import User
from shop.models import Product


class Command(BaseCommand):
    help = "Seed demo data: admin user and sample products"

    def handle(self, *args, **options):
        if not User.objects.filter(username="admin").exists():
            User.objects.create_superuser("admin", "admin@example.com", "adminpass")
            self.stdout.write(self.style.SUCCESS("Created admin user (admin/adminpass)"))
        else:
            self.stdout.write("Admin user already exists")

        products = [
            ("T-shirt", 1999, 50),
            ("Sneakers", 8999, 20),
            ("Cap", 1299, 100),
            ("Backpack", 5999, 15),
            ("Socks", 799, 200),
        ]

        for name, price_cents, inventory in products:
            obj, created = Product.objects.get_or_create(
                name=name,
                defaults={"price_cents": price_cents, "inventory": inventory, "description": f"{name} description"},
            )
            if created:
                self.stdout.write(self.style.SUCCESS(f"Created product: {name}"))
            else:
                self.stdout.write(f"Product exists: {name}")

        self.stdout.write(self.style.SUCCESS("Seeding complete"))


