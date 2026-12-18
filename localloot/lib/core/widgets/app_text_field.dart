import 'package:material_ui/material_ui.dart'; // Imports the Material design widgets
import 'package:flutter/services.dart'; // Imports access to system services such as assets and text input rules

import '../app_colors.dart'; // Imports the app colors

InputDecoration appInputDecoration( // The shared look of all input fields
  String label, { // Takes the label of the field
  String? hint, // Takes the hint
  Widget? suffix, // Takes the suffix
  IconData? prefix, // Takes the prefix
}) { // Starts the function body
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder( // Helper that draws the border in a given colour and width
        borderRadius: BorderRadius.circular(12), // Rounds the corners: radius 12
        borderSide: BorderSide(color: c, width: w), // The line around the shape
      );

  return InputDecoration( // Returns the widget: label, icon and border of the text field
    labelText: label, // Shows the label
    hintText: hint, // Shows the example text
    filled: true, // Gives the field a background: yes
    fillColor: AppColors.card, // Background of the field: dark green
    counterText: '', // Hides the letter counter
    prefixIcon: prefix == null ? null : Icon(prefix, color: AppColors.textMuted), // The icon at the start of the field
    suffixIcon: suffix, // The icon at the end of the field
    labelStyle: const TextStyle(color: AppColors.textMuted), // Size, weight and colour of the text
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), // Space inside the field
    border: border(AppColors.line), // The line around it
    enabledBorder: border(AppColors.line), // Border when not in use
    focusedBorder: border(AppColors.primary, 2), // Border while typing
    errorBorder: border(AppColors.danger), // Red border when the value is wrong
    focusedErrorBorder: border(AppColors.danger, 2), // Thicker red border while correcting it
  );
}

/// Text input used on every form.
/// Give either controller or initialValue, not both.
class AppTextField extends StatelessWidget { // The app text field widget; it holds no changing state
  final TextEditingController? controller; // Holds the controller (may be empty)
  final String? initialValue; // Holds the initial value (text, may be empty)
  final String label; // Holds the label (text)
  final String? hint; // Holds the hint (text, may be empty)
  final FormFieldValidator<String>? validator; // Holds the validator (may be empty)
  final TextInputType? keyboardType; // Holds the keyboard type (may be empty)
  final bool obscureText; // Whether the typed text is hidden
  final int maxLines; // Holds the max lines (whole number)
  final int? maxLength; // Holds the max length (whole number, may be empty)
  final Widget? suffix; // Holds the suffix (may be empty)
  final IconData? prefixIcon; // Holds the prefix icon (may be empty)
  final ValueChanged<String>? onChanged; // Holds the action when the value changes (may be empty)
  final List<TextInputFormatter>? inputFormatters; // Holds the input formatters (may be empty)
  final bool enabled; // Whether it can be used

  const AppTextField({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.label, // The label (required)
    this.controller, // The controller (optional)
    this.initialValue, // The initial value (optional)
    this.hint, // The hint (optional)
    this.validator, // The validator (optional)
    this.keyboardType, // The keyboard type (optional)
    this.obscureText = false, // The obscure text; default: false
    this.maxLines = 1, // The max lines; default: 1
    this.maxLength, // The max length (optional)
    this.suffix, // The suffix (optional)
    this.prefixIcon, // The prefix icon (optional)
    this.onChanged, // The action when the value changes (optional)
    this.inputFormatters, // The input formatters (optional)
    this.enabled = true, // The enabled; default: true
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.only(bottom: 14), // Space inside, around the content
      child: TextFormField( // The content inside
        controller: controller, // Holds and reads the typed text
        initialValue: controller == null ? initialValue : null, // The starting value
        validator: validator, // Checks the value before the form is sent
        // Clears an error as soon as it is fixed, without showing new ones early.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError, // Checks again while the user corrects an error
        keyboardType: keyboardType, // Which keyboard opens
        obscureText: obscureText, // Hides the typed text, as for passwords
        maxLines: obscureText ? 1 : maxLines, // Most lines to show
        maxLength: maxLength, // Most characters allowed
        enabled: enabled, // Whether it can be used
        onChanged: onChanged, // What happens when the value changes
        inputFormatters: inputFormatters, // Limits which characters can be typed
        decoration: appInputDecoration(label, hint: hint, suffix: suffix, prefix: prefixIcon), // How the box looks
      ),
    );
  }
}

/// Dropdown with the same look as AppTextField.
class AppDropdown extends StatelessWidget { // The app dropdown widget; it holds no changing state
  final String label; // Holds the label (text)
  final String? value; // Holds the value (text, may be empty)
  final List<String> items; // Holds the items (list of texts)
  final ValueChanged<String?> onChanged; // Holds the action when the value changes
  final FormFieldValidator<String>? validator; // Holds the validator (may be empty)

  const AppDropdown({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.label, // The label (required)
    required this.value, // The value (required)
    required this.items, // The items (required)
    required this.onChanged, // The action when the value changes (required)
    this.validator, // The validator (optional)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Padding( // Returns the widget: adds empty space around its child
      padding: const EdgeInsets.only(bottom: 14), // Space inside, around the content
      child: DropdownButtonFormField<String>( // The content inside
        initialValue: value, // The starting value
        isExpanded: true, // Is expanded: yes
        validator: validator, // Checks the value before the form is sent
        autovalidateMode: AutovalidateMode.onUserInteractionIfError, // Checks again while the user corrects an error
        decoration: appInputDecoration(label), // How the box looks
        items: items // Uses the given choices
            .map((e) => DropdownMenuItem<String>(value: e, child: Text(e))) // Makes one dropdown item for each choice
            .toList(), // Turns the result into a list
        onChanged: onChanged, // What happens when the value changes
      ),
    );
  }
}

/// A wrap of selectable chips (accessories, payment preferences, ...).
class MultiChips extends StatelessWidget { // The multi chips widget; it holds no changing state
  final List<String> options; // Holds the options (list of texts)
  final List<String> selected; // Holds the selected (list of texts)
  final ValueChanged<String> onToggle; // What to do when a choice is tapped

  const MultiChips({ // Constructor; its values are listed below
    super.key, // The widget key, passed to the parent
    required this.options, // The options (required)
    required this.selected, // The selected (required)
    required this.onToggle, // What to do when a choice is tapped (required)
  });

  @override // Replaces the version from the parent class
  Widget build(BuildContext context) { // Draws this widget
    return Wrap( // Returns the widget: places items in a row and wraps to the next line
      spacing: 8, // Space between items in a row: 8
      runSpacing: 8, // Space between rows: 8
      children: options.map((o) { // The items inside, in order
        final sel = selected.contains(o); // Whether this option is selected
        return FilterChip( // Returns the widget: a chip that can be switched on or off
          label: Text(o), // Shows a piece of text
          selected: sel, // Whether it is selected
          backgroundColor: AppColors.card, // Background colour: dark green
          selectedColor: AppColors.primary, // Selected color: bright green
          checkmarkColor: AppColors.onPrimary, // Checkmark color: dark
          side: const BorderSide(color: AppColors.line), // The line around the shape
          labelStyle: TextStyle(color: sel ? AppColors.onPrimary : AppColors.text), // Size, weight and colour of the text
          onSelected: (_) => onToggle(o), // What happens when it is selected
        );
      }).toList(), // Turns the chips into a list
    );
  }
}
