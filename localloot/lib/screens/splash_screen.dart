import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets

import '../core/app_colors.dart'; // Imports the app colors
import '../core/constants.dart'; // Imports the constants

/// The logo and name, shown while the app starts.
class SplashScreen extends StatelessWidget { // The splash screen widget; it holds no changing state
  const SplashScreen({super.key}); // Constructor

  static const image = AssetImage('assets/images/splash.png'); // The splash image inside the app

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Scaffold( // Returns the widget: the basic page layout
      backgroundColor: AppColors.splash, // Background colour: the app's "splash" colour
      body: Center( // Centres its child
        child: Image(image: image, width: 280, semanticLabel: kAppName), // Shows an image
      ),
    );
  }
}
