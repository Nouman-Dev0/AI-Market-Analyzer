import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';
import '../core/constants.dart';

/// The logo and name, shown while the app starts.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  static const image = AssetImage('assets/images/splash.png');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.splash,
      body: Center(
        child: Image(image: image, width: 280, semanticLabel: kAppName),
      ),
    );
  }
}
