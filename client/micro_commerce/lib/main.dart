import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers.dart';
import 'services.dart';
import 'screens.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Root Widget of the application.
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiService>(create: (_) => ApiService()),
        ChangeNotifierProvider<AuthProvider>(create: (ctx) => AuthProvider(ctx.read<ApiService>())),
        ChangeNotifierProvider<ProductProvider>(create: (ctx) => ProductProvider(ctx.read<ApiService>())),
        ChangeNotifierProvider<CartProvider>(create: (ctx) => CartProvider(ctx.read<ApiService>())),
      ],
      child: MaterialApp(
        title: 'Micro Commerce',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const LoginScreen(),
      ),
    );
  }
}

