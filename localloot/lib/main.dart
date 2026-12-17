
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'firebase_options.dart';

import 'core/constants.dart';
import 'core/app_theme.dart';

import 'providers/analysis_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/listing_provider.dart';
import 'providers/order_provider.dart';

import 'screens/auth/auth_gate.dart';

import 'services/contact_service.dart';
import 'services/service_registry.dart';
import 'services/supabase_contact_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_listing_service.dart';
import 'services/emulator_photo_storage.dart';
import 'services/supabase_analysis.dart';
import 'services/supabase_photo_storage.dart';
import 'services/firestore_order_service.dart';
import 'services/order_receipt_storage.dart';
import 'services/gemini_service.dart';
import 'services/combined_report_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  const useEmulators =
      kDebugMode && bool.fromEnvironment('USE_EMULATORS');

  if (useEmulators) {
    await _useEmulators();
  }

  // Connect backend services.
  ServiceRegistry.auth = FirebaseAuthService();

  ServiceRegistry.listings = FirestoreListingService(
    photos: useEmulators ? EmulatorPhotoStorage() : SupabasePhotoStorage(),
  );

  ServiceRegistry.contacts =
      useEmulators ? LocalContactService() : SupabaseContactService();

  ServiceRegistry.orders = FirestoreOrderService(
    receiptStorage: OrderReceiptStorage(),
  );

  ServiceRegistry.analysis = GeminiService(
    call: useEmulators ? null : supabaseAnalysis(),
  );

  // Connect combined Deal Report service.
  ServiceRegistry.reports = CombinedReportService(
    analysis: ServiceRegistry.analysis,
    prices: ServiceRegistry.prices,
  );

  runApp(const LocalLootApp());
}

/// Configure Firebase emulators for local development.
Future<void> _useEmulators() async {
  const configuredHost =
      String.fromEnvironment('FIREBASE_EMULATOR_HOST');

  final host = configuredHost.isNotEmpty
      ? configuredHost
      : (kIsWeb ? '127.0.0.1' : '10.0.2.2');

  FirebaseFirestore.instance.useFirestoreEmulator(
    host,
    8080,
  );

  FirebaseFunctions.instanceFor(region: 'us-central1')
      .useFunctionsEmulator(host, 5001);

  await FirebaseStorage.instance.useStorageEmulator(
    host,
    9199,
  );

  await FirebaseAuth.instance.useAuthEmulator(
    host,
    9099,
  );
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
