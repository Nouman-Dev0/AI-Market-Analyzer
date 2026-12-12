
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'core/constants.dart';
import 'core/app_theme.dart';

import 'providers/auth_provider.dart';
import 'providers/listing_provider.dart';
import 'providers/order_provider.dart';

import 'screens/auth/auth_gate.dart';
import 'services/service_registry.dart';
import 'services/firebase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  ServiceRegistry.auth = FirebaseAuthService();

  runApp(const LocalLootApp());
}

class LocalLootApp extends StatelessWidget {
  const LocalLootApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider()..init(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ListingProvider>(
          create: (_) => ListingProvider(),
          update: (_, auth, previous) {
            return previous!..onUserChanged(auth.user?.id);
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, OrderProvider>(
          create: (_) => OrderProvider(),
          update: (_, auth, previous) {
            return previous!..onUserChanged(auth.user?.id);
          },
        ),
      ],
      child: MaterialApp(
        title: kAppName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}
