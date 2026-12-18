import 'package:cloud_firestore/cloud_firestore.dart'; // Imports the Firestore database
import 'package:cloud_functions/cloud_functions.dart'; // Imports Firebase Cloud Functions
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth; // Imports Firebase login
import 'package:flutter/foundation.dart'; // Imports Flutter basics such as ChangeNotifier and debugPrint
import 'package:flutter/services.dart' show SystemUiOverlayStyle; // Imports the status bar style
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens
import 'package:firebase_core/firebase_core.dart'; // Imports the Firebase startup code
import 'package:firebase_storage/firebase_storage.dart'; // Imports Firebase file storage

import 'firebase_options.dart'; // Imports the firebase options

import 'core/constants.dart'; // Imports the constants
import 'core/app_theme.dart'; // Imports the app theme
import 'core/app_colors.dart'; // Imports the app colors
import 'core/theme_controller.dart'; // Imports the light/dark theme controller

import 'providers/analysis_provider.dart'; // Imports the analysis provider
import 'providers/auth_provider.dart'; // Imports the auth provider
import 'providers/listing_provider.dart'; // Imports the listing provider
import 'providers/order_provider.dart'; // Imports the order provider

import 'screens/auth/auth_gate.dart'; // Imports the auth gate

import 'services/contact_service.dart'; // Imports the contact service
import 'services/service_registry.dart'; // Imports the service registry
import 'services/supabase_contact_service.dart'; // Imports the supabase contact service
import 'services/firebase_auth_service.dart'; // Imports the firebase auth service
import 'services/firestore_listing_service.dart'; // Imports the firestore listing service
import 'services/emulator_photo_storage.dart'; // Imports the emulator photo storage
import 'services/supabase_analysis.dart'; // Imports the supabase analysis
import 'services/supabase_photo_storage.dart'; // Imports the supabase photo storage
import 'services/firestore_order_service.dart'; // Imports the firestore order service
import 'services/order_receipt_storage.dart'; // Imports the order receipt storage
import 'services/gemini_service.dart'; // Imports the gemini service
import 'services/combined_report_service.dart'; // Imports the combined report service

Future<void> main() async { // The app starts here
  WidgetsFlutterBinding.ensureInitialized(); // Prepares Flutter before other startup work

  final themeController = await ThemeController.load(); // Reads the saved light/dark choice

  await Firebase.initializeApp( // Connects the app to Firebase
    options: DefaultFirebaseOptions.currentPlatform, // Uses the settings for this platform
  );

  const useEmulators = // Whether to use the local test servers
      kDebugMode && bool.fromEnvironment('USE_EMULATORS'); // Only in debug builds, and only when asked for

  if (useEmulators) { // When testing locally
    await _useEmulators(); // Connects to the local servers
  }

  // Connect backend services.
  ServiceRegistry.auth = FirebaseAuthService(); // Uses Firebase for accounts

  ServiceRegistry.listings = FirestoreListingService( // Uses Firestore for listings
    photos: useEmulators ? EmulatorPhotoStorage() : SupabasePhotoStorage(), // Sets the photos
  );

  ServiceRegistry.contacts = // Chooses how phone numbers are handled
      useEmulators ? LocalContactService() : SupabaseContactService(); // A local version for testing, Supabase otherwise

  ServiceRegistry.orders = FirestoreOrderService( // Uses Firestore for orders
    receiptStorage: OrderReceiptStorage(), // Where payment receipts are stored
  );

  ServiceRegistry.analysis = GeminiService( // Uses Gemini for the AI observations
    call: useEmulators ? null : supabaseAnalysis(), // Locally uses the default; online uses Supabase
  );

  // Connect combined Deal Report service.
  ServiceRegistry.reports = CombinedReportService( // Combines AI, prices and rules into one report
    analysis: ServiceRegistry.analysis, // Sets the AI observations
    prices: ServiceRegistry.prices, // Uses the shared price service
  );

  runApp(LocalLootApp(themeController: themeController)); // Shows the app on the screen
}

/// Configure Firebase emulators for local development.
Future<void> _useEmulators() async { // Connects the app to the local test servers
  const configuredHost = // An address given when the app was started
      String.fromEnvironment('FIREBASE_EMULATOR_HOST'); // Reads it from the start command

  final host = configuredHost.isNotEmpty // Chooses the address of the computer
      ? configuredHost // Uses the given address
      : (kIsWeb ? '127.0.0.1' : '10.0.2.2'); // Browser or Android emulator address

  FirebaseFirestore.instance.useFirestoreEmulator( // Uses the local Firestore
    host, // The address of the computer
    8080, // The port of local Firestore
  );

  FirebaseFunctions.instanceFor(region: 'us-central1') // Gets Cloud Functions in this region
      .useFunctionsEmulator(host, 5001); // Uses the local functions on port 5001

  await FirebaseStorage.instance.useStorageEmulator( // Uses the local file storage
    host, // The address of the computer
    9199, // The port of local storage
  );

  await FirebaseAuth.instance.useAuthEmulator( // Uses the local login server
    host, // The address of the computer
    9099, // The port of the local login server
  );
}

class LocalLootApp extends StatelessWidget { // The local loot app widget; it holds no changing state
  final ThemeController themeController; // The light/dark theme choice
  const LocalLootApp({super.key, required this.themeController}); // Constructor

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return MultiProvider( // Returns the widget: shares several providers at once
      providers: [ // The shared state objects
        ChangeNotifierProvider<ThemeController>.value( // Shares the light/dark choice with the screens
          value: themeController, // The object made in main()
        ),

        ChangeNotifierProvider( // Creates a provider and shares it with the screens below
          create: (_) => AuthProvider()..init(), // Creates the object
        ),

        ChangeNotifierProxyProvider<AuthProvider, ListingProvider>( // Gives the listing state the signed-in user
          create: (_) => ListingProvider(), // Creates the object
          update: (_, auth, previous) { // Runs when the login changes
            return previous!..onUserChanged(auth.user?.id); // Clears the data of the previous user
          },
        ),

        ChangeNotifierProxyProvider<AuthProvider, OrderProvider>( // Gives the order state the signed-in user
          create: (_) => OrderProvider(), // Creates the object
          update: (_, auth, previous) { // Runs when the login changes
            return previous!..onUserChanged(auth.user?.id); // Clears the data of the previous user
          },
        ),

        ProxyProvider<AuthProvider, AnalysisProvider>( // Gives the report state the signed-in user
          create: (_) => AnalysisProvider(), // Creates the object
          update: (_, auth, previous) { // Runs when the login changes
            return previous!..onUserChanged(auth.user?.id); // Clears the data of the previous user
          },
        ),
      ],
      child: Consumer<ThemeController>( // Redraws the app when the theme changes
        builder: (context, theme, _) => MaterialApp( // The root of the app
          title: kAppName, // The title
          debugShowCheckedModeBanner: false, // Hides the "debug" label
          theme: AppTheme.current, // Colours and fonts of the app (light or dark)
          themeAnimationDuration: Duration.zero, // Switches at once, so colours never mix
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>( // Status bar icons follow the theme
            value: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark, // Light icons on dark, dark icons on light
            child: child ?? const SizedBox.shrink(), // The app itself
          ),
          home: const AuthGate(), // The first screen
        ),
      ),
    );
  }
}