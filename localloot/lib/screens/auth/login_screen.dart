
import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_colors.dart'; // Imports the app colors
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/utils/validators.dart'; // Imports the validators
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/app_text_field.dart'; // Imports the app text field
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../providers/auth_provider.dart'; // Imports the auth provider
import 'signup_screen.dart'; // Imports the signup screen

class LoginScreen extends StatefulWidget { // The login screen widget; it can change while open
  const LoginScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<LoginScreen> createState() => _LoginScreenState(); // Creates the state object for this widget
}

class _LoginScreenState extends State<LoginScreen> { // The changing state of the login screen
  final _formKey = GlobalKey<FormState>(); // Lets the code check the whole form
  final _email = TextEditingController(); // Holds the typed email
  final _password = TextEditingController(); // Holds the typed password

  bool _hidePassword = true; // Remembers "hide password"; starts as yes
  bool _resetBusy = false; // Remembers "reset busy"; starts as no

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first

    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<AuthProvider>().clearMessages(); // Removes old messages when the screen opens
    });
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _email.dispose(); // Frees the email object from memory
    _password.dispose(); // Frees the password object from memory
    super.dispose(); // Runs Flutter's own cleanup
  }

  Future<void> _login() async { // Handles "login" when the user asks for it
    if (!_formKey.currentState!.validate()) return; // Stops if a field is not filled in correctly

    await context.read<AuthProvider>().signIn( // Asks to log in
      _email.text.trim(), // The email without extra spaces
      _password.text, // The typed password
    );
  }

  Future<void> _forgotPassword() async { // Handles "forgot password" when the user asks for it
    final email = _email.text.trim(); // The email without extra spaces

    if (email.isEmpty || Validators.email(email) != null) { // The email must be valid before a link can be sent
      ScaffoldMessenger.of(context).showSnackBar( // Shows a message at the bottom
        const SnackBar( // A short message at the bottom of the screen
          content: Text('Please enter a valid email address first.'), // Shows the text "Please enter a valid email address first."
        ),
      );
      return; // Stops here
    }

    setState(() => _resetBusy = true); // Updates "reset busy" and redraws

    try { // Try this; errors are handled below
      final sent = await context.read<AuthProvider>().sendPasswordResetEmail(email); // Asks for the password reset email

      // The reason is shown above the Log in button.
      if (!mounted || !sent) return; // Stops if it failed or the screen was closed

      ScaffoldMessenger.of(context).showSnackBar( // Shows a message at the bottom
        const SnackBar( // A short message at the bottom of the screen
          content: Text( // Shows a piece of text
            'Password reset email sent. Please check your inbox and spam folder.', // The text to show
          ),
          backgroundColor: AppColors.raised, // Background colour: lighter dark green
          duration: Duration(seconds: 5), // How long it is shown
        ),
      );
    } finally { // Always runs, after success or failure
      if (mounted) { // Only when the screen is still open
        setState(() => _resetBusy = false); // Updates "reset busy" and redraws
      }
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes

    return Scaffold( // Returns the widget: the basic page layout
      body: SafeArea( // Keeps content away from the notch and system bars
        child: Center( // Centres its child
          child: SingleChildScrollView( // Makes the content scroll when it is too tall
            padding: const EdgeInsets.all(24), // Space inside, around the content: 24 on every side
            child: Form( // Groups the fields so they can be checked together
              key: _formKey, // Identifies this item
              child: Column( // Places the items below one another
                children: [ // The items inside, in order
                  const LogoMark(size: 84), // The round LocalLoot logo
                  const SizedBox(height: 14), // Empty space, 14 high

                  Text( // Shows a piece of text
                    kAppName, // Shows the name of the app
                    style: AppTheme.heading(size: 34), // How it looks
                  ),

                  const SizedBox(height: 4), // Empty space, 4 high

                  const Text( // Shows a piece of text
                    kTagline, // Shows the slogan
                    style: TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
                  ),

                  const SizedBox(height: 32), // Empty space, 32 high

                  AppTextField( // The app's standard text field
                    controller: _email, // Holds and reads the typed text
                    label: 'Email', // The label: 'Email'
                    prefixIcon: Icons.email_outlined, // The icon at the start of the field: email icon
                    keyboardType: TextInputType.emailAddress, // Which keyboard opens: email address
                    validator: Validators.email, // Checks the value before the form is sent
                  ),

                  AppTextField( // The app's standard text field
                    controller: _password, // Holds and reads the typed text
                    label: 'Password', // The label: 'Password'
                    prefixIcon: Icons.lock_outline, // The icon at the start of the field: lock icon
                    obscureText: _hidePassword, // Hides the typed text, as for passwords
                    validator: (v) => Validators.required(v, 'Password'), // Checks the value before the form is sent
                    suffix: IconButton( // A button with only an icon
                      icon: Icon( // Shows an icon
                        _hidePassword // Chooses the eye icon
                            ? Icons.visibility_off // Crossed-out eye while the password is hidden
                            : Icons.visibility, // Open eye while the password is visible
                      ),
                      onPressed: () { // What happens when the button is pressed
                        setState(() { // Changes the values and redraws the screen
                          _hidePassword = !_hidePassword; // Switches between hidden and visible
                        });
                      },
                    ),
                  ),

                  Align( // Positions its child inside the space
                    alignment: Alignment.centerRight, // Where the child is placed: center right
                    child: TextButton( // A button that looks like plain text
                      onPressed: (_resetBusy || auth.busy) // Cannot be pressed while something is running
                          ? null // If so: nothing
                          : _forgotPassword, // Otherwise sends the reset email
                      child: _resetBusy // Shows a spinner while the email is being sent
                          ? const SizedBox( // If so: a box with a fixed size
                              width: 18, // Width: 18
                              height: 18, // Height: 18
                              child: CircularProgressIndicator( // A spinning loading circle
                                strokeWidth: 2, // Thickness of the line: 2
                              ),
                            )
                          : const Text( // If not: shows a piece of text
                              'Forgot Password?', // The text to show
                              style: TextStyle( // Size, weight and colour of the text
                                color: AppColors.primary, // Colour: bright green
                                fontWeight: FontWeight.w600, // How bold the text is: weight 600
                              ),
                            ),
                    ),
                  ),

                  if (auth.error != null) // Only when there is an error
                    InlineMessage(text: auth.error!), // A small message box inside the page

                  const SizedBox(height: 6), // Empty space, 6 high

                  AppButton( // The app's standard button
                    label: 'Log in', // The label: 'Log in'
                    onPressed: _login, // What happens when the button is pressed
                    loading: auth.busy, // Shows a spinner while working
                  ),

                  const SizedBox(height: 14), // Empty space, 14 high

                  TextButton( // A button that looks like plain text
                    onPressed: () => Navigator.push( // What happens when the button is pressed
                      context, // Passes the current screen context
                      MaterialPageRoute( // Opens a new full screen
                        builder: (_) => const SignupScreen(), // Builds the widget
                      ),
                    ),
                    child: const Text( // Shows a piece of text
                      'New here? Create an account', // The text to show
                      style: TextStyle( // Size, weight and colour of the text
                        color: AppColors.primary, // Colour: bright green
                        fontWeight: FontWeight.w600, // How bold the text is: weight 600
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
