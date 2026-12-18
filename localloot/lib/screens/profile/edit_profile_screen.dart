import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:flutter/services.dart'; // Imports access to system services such as assets and text input rules
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/utils/validators.dart'; // Imports the validators
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/app_text_field.dart'; // Imports the app text field
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../providers/auth_provider.dart'; // Imports the auth provider

/// Change name, phone and city. The email is tied to the account, so it is
/// shown but cannot be edited.
class EditProfileScreen extends StatefulWidget { // The edit profile screen widget; it can change while open
  /// True when signup was interrupted: there is no screen to go back to, and
  /// AuthGate opens the app once the details are saved.
  final bool finishing; // Whether a half-finished signup is being completed

  const EditProfileScreen({super.key, this.finishing = false}); // Constructor with the values this widget needs

  @override // Replaces the version from the parent class
  State<EditProfileScreen> createState() => _EditProfileScreenState(); // Creates the state object for this widget
}

class _EditProfileScreenState extends State<EditProfileScreen> { // The changing state of the edit profile screen
  final _formKey = GlobalKey<FormState>(); // Lets the code check the whole form
  late final TextEditingController _name; // Holds the name
  late final TextEditingController _phone; // Holds the phone number
  String? _city; // Holds the city (text, may be empty)

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    final user = context.read<AuthProvider>().user; // The signed-in user
    _name = TextEditingController(text: user?.fullName ?? ''); // Starts with the saved name
    _phone = TextEditingController(text: user?.phone ?? ''); // Starts with the saved phone number
    _city = kCities.contains(user?.city) ? user?.city : null; // Starts with the saved city, if it is in the list
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<AuthProvider>().clearMessages(); // Removes old messages when the screen opens
    });
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _name.dispose(); // Frees the name object from memory
    _phone.dispose(); // Frees the phone object from memory
    super.dispose(); // Runs Flutter's own cleanup
  }

  Future<void> _save() async { // Handles "save" when the user asks for it
    if (!_formKey.currentState!.validate()) return; // Stops if a field is not filled in correctly
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    final navigator = Navigator.of(context); // Used to open and close screens
    final ok = await context.read<AuthProvider>().updateProfile( // Asks to save the profile
          fullName: _name.text.trim(), // Sets the person's full name
          phone: Validators.normalizePhone(_phone.text), // Sets the phone number
          city: _city!, // Sets the city
        );
    if (ok && !widget.finishing) { // After success, when there is a screen to go back to
      navigator.pop(); // Closes the screen
      messenger.showSnackBar(const SnackBar(content: Text('Profile updated.'))); // Shows the result at the bottom
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: Text(widget.finishing ? 'Finish your profile' : 'Edit profile')), // The bar at the top of the screen
      body: SafeArea( // Keeps content away from the notch and system bars
        child: SingleChildScrollView( // Makes the content scroll when it is too tall
          padding: const EdgeInsets.all(20), // Space inside, around the content: 20 on every side
          child: Form( // Groups the fields so they can be checked together
            key: _formKey, // Identifies this item
            child: Column( // Places the items below one another
              children: [ // The items inside, in order
                if (widget.finishing) // Only when finishing an interrupted signup
                  const InlineMessage( // A small message box inside the page
                    text: 'Your account is ready, but some details are missing. Please add them to continue.', // The text to show: 'Your account is ready, but some details are missing. Please add them to continue.'
                    isError: false, // Whether it is shown as an error: no
                  ),
                AppTextField( // The app's standard text field
                  controller: _name, // Holds and reads the typed text
                  label: 'Full name', // The label: 'Full name'
                  prefixIcon: Icons.person_outline, // The icon at the start of the field: person icon
                  validator: Validators.name, // Checks the value before the form is sent
                ),
                AppTextField( // The app's standard text field
                  label: 'Email (cannot be changed)', // The label: 'Email (cannot be changed)'
                  initialValue: auth.user?.email ?? '', // The starting value
                  prefixIcon: Icons.email_outlined, // The icon at the start of the field: email icon
                  enabled: false, // Whether it can be used: no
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
                if (auth.error != null) InlineMessage(text: auth.error!), // Shows the error, if there is one
                const SizedBox(height: 6), // Empty space, 6 high
                AppButton(label: 'Save changes', onPressed: _save, loading: auth.busy), // The app's standard button
                if (widget.finishing) // Only when finishing an interrupted signup
                  TextButton( // A button that looks like plain text
                    onPressed: auth.busy ? null : () => context.read<AuthProvider>().signOut(), // What happens when the button is pressed
                    child: const Text('Use a different account'), // Shows the text "Use a different account"
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
