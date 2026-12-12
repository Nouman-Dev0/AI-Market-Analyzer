import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/listing_provider.dart';
import 'providers/order_provider.dart';
import 'screens/auth/auth_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // STORAGE / AI DUO: initialise Firebase here and plug in the real services
  // before runApp (make main async for this). For example:
  //   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  //   ServiceRegistry.auth = FirebaseAuthService();
  //   ServiceRegistry.listings = FirestoreListingService();
  //   ServiceRegistry.orders = FirestoreOrderService();
  //   ServiceRegistry.reports = AiReportService();

  runApp(const LocalLootApp());
}

class LocalLootApp extends StatelessWidget {
  const LocalLootApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        // These two clear their data whenever a different person signs in or out.
        ChangeNotifierProxyProvider<AuthProvider, ListingProvider>(
          create: (_) => ListingProvider(),
          update: (_, auth, previous) => previous!..onUserChanged(auth.user?.id),
        ),
        ChangeNotifierProxyProvider<AuthProvider, OrderProvider>(
          create: (_) => OrderProvider(),
          update: (_, auth, previous) => previous!..onUserChanged(auth.user?.id),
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
