from django.db import transaction
from django.db.models import F
from rest_framework import viewsets, permissions, status
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.response import Response

from .models import Product, CartItem, Order, OrderItem
from .serializers import (
    ProductSerializer,
    CartItemSerializer,
    OrderSerializer,
    RegisterSerializer,
)


class IsAdminOrReadOnly(permissions.BasePermission):
    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return bool(request.user and request.user.is_staff)


class ProductViewSet(viewsets.ModelViewSet):
    queryset = Product.objects.all()
    serializer_class = ProductSerializer
    permission_classes = [IsAdminOrReadOnly]

    def get_queryset(self):
        qs = super().get_queryset()
        name = self.request.query_params.get("q")
        is_active = self.request.query_params.get("active")
        if name:
            qs = qs.filter(name__icontains=name)
        if is_active is not None:
            qs = qs.filter(is_active=is_active.lower() == "true")
        return qs


class CartItemViewSet(viewsets.ModelViewSet):
    serializer_class = CartItemSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return (
            CartItem.objects.filter(user=self.request.user)
            .select_related("product")
            .order_by("id")
        )

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

    def create(self, request, *args, **kwargs):
        user = request.user
        product_id = request.data.get("product")
        quantity = request.data.get("quantity")
        try:
            quantity = int(quantity)
        except (TypeError, ValueError):
            return Response({"detail": "Invalid quantity"}, status=status.HTTP_400_BAD_REQUEST)
        if quantity <= 0:
            return Response({"detail": "Quantity must be positive"}, status=status.HTTP_400_BAD_REQUEST)

        if not product_id:
            return Response({"detail": "Product is required"}, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            # Lock existing row if present to avoid race conditions
            item = (
                CartItem.objects.select_for_update()
                .filter(user=user, product_id=product_id)
                .first()
            )
            if item:
                item.quantity = item.quantity + quantity
                item.save()
                serializer = self.get_serializer(item)
                headers = self.get_success_headers(serializer.data)
                return Response(serializer.data, status=status.HTTP_200_OK, headers=headers)
            else:
                serializer = self.get_serializer(data={"product": product_id, "quantity": quantity})
                serializer.is_valid(raise_exception=True)
                self.perform_create(serializer)
                headers = self.get_success_headers(serializer.data)
                return Response(serializer.data, status=status.HTTP_201_CREATED, headers=headers)

    def partial_update(self, request, *args, **kwargs):
        instance = self.get_object()
        qty = request.data.get("quantity")
        if qty is not None:
            try:
                qty = int(qty)
            except (TypeError, ValueError):
                return Response({"detail": "Invalid quantity"}, status=status.HTTP_400_BAD_REQUEST)
            if qty <= 0:
                instance.delete()
                return Response(status=status.HTTP_204_NO_CONTENT)
        return super().partial_update(request, *args, **kwargs)

    def update(self, request, *args, **kwargs):
        instance = self.get_object()
        qty = request.data.get("quantity")
        if qty is not None:
            try:
                qty = int(qty)
            except (TypeError, ValueError):
                return Response({"detail": "Invalid quantity"}, status=status.HTTP_400_BAD_REQUEST)
            if qty <= 0:
                instance.delete()
                return Response(status=status.HTTP_204_NO_CONTENT)
        return super().update(request, *args, **kwargs)


class OrderViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = OrderSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Order.objects.filter(user=self.request.user).prefetch_related("items__product")

    @action(methods=["post"], detail=False)
    def checkout(self, request):
        user = request.user
        cart_items = CartItem.objects.filter(user=user).select_related("product")
        if not cart_items.exists():
            return Response({"detail": "Cart is empty"}, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            order = Order.objects.create(user=user, total_cents=0)
            total = 0
            for item in cart_items:
                product = item.product
                if item.quantity > product.inventory:
                    transaction.set_rollback(True)
                    return Response(
                        {"detail": f"Product '{product.name}' is out of stock"},
                        status=status.HTTP_400_BAD_REQUEST,
                    )
                OrderItem.objects.create(
                    order=order,
                    product=product,
                    unit_price_cents=product.price_cents,
                    quantity=item.quantity,
                )
                total += product.price_cents * item.quantity
                Product.objects.filter(pk=product.pk).update(
                    inventory=F("inventory") - item.quantity
                )

            order.total_cents = total
            order.save()
            cart_items.delete()
            return Response(OrderSerializer(order).data, status=status.HTTP_201_CREATED)


@api_view(["POST"])
@permission_classes([permissions.AllowAny])
def register(request):
    serializer = RegisterSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    user = serializer.save()
    return Response({"id": user.id, "username": user.username, "email": user.email}, status=status.HTTP_201_CREATED)

# Create your views here.
