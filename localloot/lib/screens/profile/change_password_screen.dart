import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:provider/provider.dart'; // Imports Provider, which shares app state with the screens

import '../../core/constants.dart'; // Imports the constants
import '../../core/utils/validators.dart'; // Imports the validators
import '../../core/widgets/app_button.dart'; // Imports the app button
import '../../core/widgets/app_text_field.dart'; // Imports the app text field
import '../../core/widgets/error_state.dart'; // Imports the error state
import '../../providers/auth_provider.dart'; // Imports the auth provider

/// Old password, new password (same 8-character rule as signup), confirm.
class ChangePasswordScreen extends StatefulWidget { // The change password screen widget; it can change while open
  const ChangePasswordScreen({super.key}); // Constructor

  @override // Replaces the version from the parent class
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState(); // Creates the state object for this widget
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> { // The changing state of the change password screen
  final _formKey = GlobalKey<FormState>(); // Lets the code check the whole form
  final _old = TextEditingController(); // Holds the typed old
  final _new = TextEditingController(); // Holds the typed new
  final _confirm = TextEditingController(); // Holds the typed confirm
  bool _hide = true; // Remembers "hide"; starts as yes

  @override // Replaces the version from the parent class
  void initState() { // Runs once when the screen opens
    super.initState(); // Runs Flutter's own setup first
    WidgetsBinding.instance.addPostFrameCallback((_) { // Runs this after the first frame is drawn
      if (mounted) context.read<AuthProvider>().clearMessages(); // Removes old messages when the screen opens
    });
  }

  @override // Replaces the version from the parent class
  void dispose() { // Runs when the screen closes
    _old.dispose(); // Frees the old object from memory
    _new.dispose(); // Frees the new object from memory
    _confirm.dispose(); // Frees the confirm object from memory
    super.dispose(); // Runs Flutter's own cleanup
  }

  Future<void> _save() async { // Handles "save" when the user asks for it
    if (!_formKey.currentState!.validate()) return; // Stops if a field is not filled in correctly
    final messenger = ScaffoldMessenger.of(context); // Used to show messages at the bottom
    final navigator = Navigator.of(context); // Used to open and close screens
    final ok = await context.read<AuthProvider>().changePassword(_old.text, _new.text); // Asks to change the password
    if (ok) { // After success
      navigator.pop(); // Closes the screen
      messenger.showSnackBar(const SnackBar(content: Text('Password changed.'))); // Shows the result at the bottom
    }
  }

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    final auth = context.watch<AuthProvider>(); // Gets the auth state and redraws when it changes
    final eye = IconButton( // The button that shows or hides passwords
      icon: Icon(_hide ? Icons.visibility_off : Icons.visibility), // Shows an icon
      onPressed: () => setState(() => _hide = !_hide), // What happens when the button is pressed
    );

    return Scaffold( // Returns the widget: the basic page layout
      appBar: AppBar(title: const Text('Change password')), // The bar at the top of the screen
      body: SafeArea( // Keeps content away from the notch and system bars
        child: SingleChildScrollView( // Makes the content scroll when it is too tall
          padding: const EdgeInsets.all(20), // Space inside, around the content: 20 on every side
          child: Form( // Groups the fields so they can be checked together
            key: _formKey, // Identifies this item
            child: Column( // Places the items below one another
              children: [ // The items inside, in order
                AppTextField( // The app's standard text field
                  controller: _old, // Holds and reads the typed text
                  label: 'Current password', // The label: 'Current password'
                  prefixIcon: Icons.lock_outline, // The icon at the start of the field: lock icon
                  obscureText: _hide, // Hides the typed text, as for passwords
                  suffix: eye, // The widget at the end of the field
                  validator: (v) => Validators.required(v, 'Current password'), // Checks the value before the form is sent
                ),
                AppTextField( // The app's standard text field
                  controller: _new, // Holds and reads the typed text
                  label: 'New password (at least $kMinPasswordLength characters)', // The label
                  prefixIcon: Icons.lock_reset, // The icon at the start of the field: lock reset icon
                  obscureText: _hide, // Hides the typed text, as for passwords
                  validator: Validators.password, // Checks the value before the form is sent
                ),
                AppTextField( // The app's standard text field
                  controller: _confirm, // Holds and reads the typed text
                  label: 'Confirm new password', // The label: 'Confirm new password'
                  prefixIcon: Icons.lock_reset, // The icon at the start of the field: lock reset icon
                  obscureText: _hide, // Hides the typed text, as for passwords
                  validator: Validators.confirmPassword(() => _new.text), // Checks the value before the form is sent
                ),
                if (auth.error != null) InlineMessage(text: auth.error!), // Shows the error, if there is one
                const SizedBox(height: 6), // Empty space, 6 high
                AppButton(label: 'Change password', onPressed: _save, loading: auth.busy), // The app's standard button
              ],
            ),
          ),
        ),
      ),
    );
  }
}
