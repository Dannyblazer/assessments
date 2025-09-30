import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models.dart';
import 'providers.dart';
import 'services.dart';
import 'config.dart';
import 'dart:convert';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _userCtrl, decoration: const InputDecoration(labelText: 'Username')),
            TextField(controller: _passCtrl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                await auth.login(_userCtrl.text, _passCtrl.text);
                if (!auth.authenticated) return;
                if (!mounted) return;
                Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ProductListScreen()));
              },
              child: const Text('Login'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
              },
              child: const Text('Create account'),
            ),
            if (auth.error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(auth.error!, style: const TextStyle(color: Colors.red)))
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _userCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String? error;
  bool submitting = false;

  @override
  Widget build(BuildContext context) {
    final api = context.read<ApiService>();
    final auth = context.read<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(controller: _userCtrl, decoration: const InputDecoration(labelText: 'Username')),
          TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
          TextField(controller: _passCtrl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: submitting
                ? null
                : () async {
                    setState(() { submitting = true; error = null; });
                    try {
                      await api.register(_userCtrl.text, _emailCtrl.text, _passCtrl.text);
                      await auth.login(_userCtrl.text, _passCtrl.text);
                      if (!mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const ProductListScreen()),
                        (route) => false,
                      );
                    } catch (e) {
                      setState(() { error = e.toString(); });
                    } finally {
                      if (mounted) setState(() { submitting = false; });
                    }
                  },
            child: const Text('Sign up'),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
        ]),
      ),
    );
  }
}

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ProductProvider>().fetch());
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    final cart = context.watch<CartProvider>();
    final auth = context.read<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())), icon: const Icon(Icons.shopping_cart)),
          IconButton(onPressed: () async { await auth.logout(); if (!mounted) return; Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen())); }, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(child: TextField(controller: _searchCtrl, decoration: const InputDecoration(hintText: 'Search products...'))),
              IconButton(onPressed: () => context.read<ProductProvider>().fetch(q: _searchCtrl.text), icon: const Icon(Icons.search))
            ]),
          ),
          if (products.loading) const LinearProgressIndicator(),
          Expanded(
            child: ListView.builder(
              itemCount: products.items.length,
              itemBuilder: (context, index) {
                final p = products.items[index];
                return ListTile(
                  title: Text(p.name),
                  subtitle: Text(p.description),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text((p.priceCents / 100).toStringAsFixed(2)),
                    const SizedBox(width: 8),
                    IconButton(icon: const Icon(Icons.add_shopping_cart), onPressed: p.inventory > 0 ? () async { await cart.add(p.id, 1); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart'))); } : null),
                  ]),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminCreateProductScreen())),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CartProvider>().refresh());
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final api = context.read<ApiService>();

    int totalCents = cart.items.fold(0, (sum, e) => sum + e.product.priceCents * e.quantity);

    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: Column(children: [
        if (cart.loading) const LinearProgressIndicator(),
        Expanded(
          child: ListView.builder(
            itemCount: cart.items.length,
            itemBuilder: (context, index) {
              final item = cart.items[index];
              return ListTile(
                title: Text(item.product.name),
                subtitle: Text('Qty: ${item.quantity}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.remove), onPressed: () => cart.updateQty(item.id, item.quantity - 1)),
                  IconButton(icon: const Icon(Icons.add), onPressed: () => cart.updateQty(item.id, item.quantity + 1)),
                  IconButton(icon: const Icon(Icons.delete), onPressed: () => cart.remove(item.id)),
                ]),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Total: ${(totalCents / 100).toStringAsFixed(2)}'),
            ElevatedButton(
              onPressed: cart.items.isEmpty ? null : () async {
                try {
                  await api.checkout();
                  if (!mounted) return;
                  await cart.refresh();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order placed')));
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Checkout failed: $e')));
                }
              },
              child: const Text('Checkout'),
            )
          ]),
        )
      ]),
    );
  }
}

class AdminCreateProductScreen extends StatefulWidget {
  const AdminCreateProductScreen({super.key});

  @override
  State<AdminCreateProductScreen> createState() => _AdminCreateProductScreenState();
}

class _AdminCreateProductScreenState extends State<AdminCreateProductScreen> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _invCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final api = context.read<ApiService>();
    return Scaffold(
      appBar: AppBar(title: const Text('New Product (Admin)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
          TextField(controller: _priceCtrl, decoration: const InputDecoration(labelText: 'Price (cents)'), keyboardType: TextInputType.number),
          TextField(controller: _invCtrl, decoration: const InputDecoration(labelText: 'Inventory'), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              try {
                await api.createProduct(
                  name: _nameCtrl.text,
                  priceCents: int.parse(_priceCtrl.text),
                  inventory: int.parse(_invCtrl.text),
                );
                if (mounted) Navigator.of(context).pop();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Create failed: $e')));
              }
            },
            child: const Text('Create'),
          )
        ]),
      ),
    );
  }
}
