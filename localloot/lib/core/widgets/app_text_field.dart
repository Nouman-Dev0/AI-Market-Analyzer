import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_colors.dart';

InputDecoration appInputDecoration(
  String label, {
  String? hint,
  Widget? suffix,
  IconData? prefix,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: w),
      );

  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    prefixIcon: prefix == null ? null : Icon(prefix, color: AppColors.muted),
    suffixIcon: suffix,
    labelStyle: const TextStyle(color: AppColors.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border(AppColors.line),
    enabledBorder: border(AppColors.line),
    focusedBorder: border(AppColors.emerald, 2),
    errorBorder: border(AppColors.danger),
    focusedErrorBorder: border(AppColors.danger, 2),
  );
}

/// Text input used on every form.
/// Give either controller or initialValue, not both.
class AppTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? initialValue;
  final String label;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final int? maxLength;
  final Widget? suffix;
  final IconData? prefixIcon;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;

  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.maxLength,
    this.suffix,
    this.prefixIcon,
    this.onChanged,
    this.inputFormatters,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        initialValue: controller == null ? initialValue : null,
        validator: validator,
        // Clears an error as soon as it is fixed, without showing new ones early.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLines: obscureText ? 1 : maxLines,
        maxLength: maxLength,
        enabled: enabled,
        onChanged: onChanged,
        inputFormatters: inputFormatters,
        decoration: appInputDecoration(label, hint: hint, suffix: suffix, prefix: prefixIcon),
      ),
    );
  }
}

/// Dropdown with the same look as AppTextField.
class AppDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final FormFieldValidator<String>? validator;

  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        validator: validator,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        decoration: appInputDecoration(label),
        items: items
            .map((e) => DropdownMenuItem<String>(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}

/// A wrap of selectable chips (accessories, payment preferences, ...).
class MultiChips extends StatelessWidget {
  final List<String> options;
  final List<String> selected;
  final ValueChanged<String> onToggle;

  const MultiChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((o) {
        final sel = selected.contains(o);
        return FilterChip(
          label: Text(o),
          selected: sel,
          backgroundColor: Colors.white,
          selectedColor: AppColors.emerald,
          checkmarkColor: Colors.white,
          side: const BorderSide(color: AppColors.line),
          labelStyle: TextStyle(color: sel ? Colors.white : AppColors.ink),
          onSelected: (_) => onToggle(o),
        );
      }).toList(),
    );
  }
}
