
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'core/constants.dart';
import 'core/app_theme.dart';

import 'providers/analysis_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/listing_provider.dart';
import 'providers/order_provider.dart';

import 'screens/auth/auth_gate.dart';

import 'services/service_registry.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_listing_service.dart';
import 'services/direct_gemini_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Connect backend services.
  ServiceRegistry.auth = FirebaseAuthService();
  ServiceRegistry.listings = FirestoreListingService();
  // On the Blaze plan, use GeminiService() instead: it keeps the key on the server.
  ServiceRegistry.analysis = DirectGeminiService();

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

        ProxyProvider<AuthProvider, AnalysisProvider>(
          create: (_) => AnalysisProvider(),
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
