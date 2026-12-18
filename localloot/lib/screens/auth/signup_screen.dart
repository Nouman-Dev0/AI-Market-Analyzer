import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:flutter/services.dart'; // Imports access to system services such as assets and text input rules
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/app_theme.dart'; // Imports the app theme
import '../../core/utils/validators.dart'; // Imports the validators
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/app_text_field.dart'; // Imports the app text field
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../providers/auth_provider.dart'; // Imports the auth provider

class SignupScreen extends StatefulWidget { // The signup screen widget; it can change while open
  const SignupScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<SignupScreen> createState() => _SignupScreenState(); // Creates the state object for this widget
}

class _SignupScreenState extends State<SignupScreen> { // The changing state of the signup screen
  final _formKey = GlobalKey<FormState>(); // Lets the code check the whole form
  final _name = TextEditingController(); // Holds the typed name
  final _email = TextEditingController(); // Holds the typed email
  final _phone = TextEditingController(); // Holds the typed phone
  final _password = TextEditingController(); // Holds the typed password
  final _confirm = TextEditingController(); // Holds the typed confirm
  String? _city; // Holds the city (text, may be empty)
  bool _hidePassword = true; // Remembers "hide password"; starts as yes

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<AuthProvider>().clearMessages(); // Removes old messages when the screen opens
    });
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _name.dispose(); // Frees the name object from memory
    _email.dispose(); // Frees the email object from memory
    _phone.dispose(); // Frees the phone object from memory
    _password.dispose(); // Frees the password object from memory
    _confirm.dispose(); // Frees the confirm object from memory
    super.dispose(); // Runs Flutter's own cleanup
  }

  Future<void> _signUp() async { // Handles "sign up" when the user asks for it
    if (!_formKey.currentState!.validate()) return; // Stops if a field is not filled in correctly
    final ok = await context.read<AuthProvider>().signUp( // Asks to create the account
          fullName: _name.text.trim(), // Sets the person's full name
          email: _email.text.trim(), // Sets the email address
          phone: Validators.normalizePhone(_phone.text), // Sets the phone number
          city: _city!, // Sets the city
          password: _password.text, // Sets the password
        );
    if (!mounted) return; // Stops if the screen was closed meanwhile
    // Back to AuthGate, which now shows the "check your email" screen.
    if (ok) Navigator.of(context).popUntil((r) => r.isFirst); // Goes back to the first screen after success
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: const Text('Create account')), // The bar at the top of the screen
      body: SafeArea( // Keeps content away from the notch and system bars
        child: SingleChildScrollView( // Makes the content scroll when it is too tall
          padding: const EdgeInsets.all(20), // Space inside, around the content: 20 on every side
          child: Form( // Groups the fields so they can be checked together
            key: _formKey, // Identifies this item
            child: Column( // Places the items below one another
              crossAxisAlignment: CrossAxisAlignment.start, // How items line up across the main direction: start
              children: [ // The items inside, in order
                Text('Join $kAppName', style: AppTheme.heading(size: 26)), // Shows a piece of text
                const SizedBox(height: 4), // Empty space, 4 high
                const Text('One account to buy and sell phones.'), // Shows the text "One account to buy and sell phones."
                const SizedBox(height: 20), // Empty space, 20 high
                AppTextField( // The app's standard text field
                  controller: _name, // Holds and reads the typed text
                  label: 'Full name', // The label: 'Full name'
                  prefixIcon: Icons.person_outline, // The icon at the start of the field: person icon
                  validator: Validators.name, // Checks the value before the form is sent
                ),
                AppTextField( // The app's standard text field
                  controller: _email, // Holds and reads the typed text
                  label: 'Email', // The label: 'Email'
                  prefixIcon: Icons.email_outlined, // The icon at the start of the field: email icon
                  keyboardType: TextInputType.emailAddress, // Which keyboard opens: email address
                  validator: Validators.email, // Checks the value before the form is sent
                ),
                AppTextField( // The app's standard text field
                  controller: _phone, // Holds and reads the typed text
                  label: 'Phone number', // The label: 'Phone number'
                  hint: '0300-1234567', // Example text shown while the field is empty: '0300-1234567'
                  prefixIcon: Icons.phone_outlined, // The icon at the start of the field: phone icon
                  keyboardType: TextInputType.phone, // Which keyboard opens: phone
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]'))], // Limits which characters can be typed
                  validator: Validators.phone, // Checks the value before the form is sent
                ),
                AppDropdown( // The app's standard dropdown
                  label: 'City', // The label: 'City'
                  value: _city, // The current value
                  items: kCities, // The choices
                  validator: (v) => Validators.required(v, 'City'), // Checks the value before the form is sent
                  onChanged: (v) => setState(() => _city = v), // What happens when the value changes
                ),
                AppTextField( // The app's standard text field
                  controller: _password, // Holds and reads the typed text
                  label: 'Password (at least $kMinPasswordLength characters)', // The label
                  prefixIcon: Icons.lock_outline, // The icon at the start of the field: lock icon
                  obscureText: _hidePassword, // Hides the typed text, as for passwords
                  validator: Validators.password, // Checks the value before the form is sent
                  suffix: IconButton( // A button with only an icon
                    icon: Icon(_hidePassword ? Icons.visibility_off : Icons.visibility), // Shows an icon
                    onPressed: () => setState(() => _hidePassword = !_hidePassword), // What happens when the button is pressed
                  ),
                ),
                AppTextField( // The app's standard text field
                  controller: _confirm, // Holds and reads the typed text
                  label: 'Confirm password', // The label: 'Confirm password'
                  prefixIcon: Icons.lock_outline, // The icon at the start of the field: lock icon
                  obscureText: _hidePassword, // Hides the typed text, as for passwords
                  validator: Validators.confirmPassword(() => _password.text), // Checks the value before the form is sent
                ),
                if (auth.error != null) InlineMessage(text: auth.error!), // Shows the error, if there is one
                const SizedBox(height: 6), // Empty space, 6 high
                AppButton(label: 'Sign up', onPressed: _signUp, loading: auth.busy), // The app's standard button
              ],
            ),
          ),
        ),
      ),
    );
  }
}
