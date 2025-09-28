import 'package:flutter/material.dart';

class PetFormField extends StatelessWidget {
  final String label;
  final String? value;
  final String? errorText;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final String? hintText;
  final bool required;

  const PetFormField({
    super.key,
    required this.label,
    this.value,
    this.errorText,
    required this.onChanged,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.hintText,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      RichText(
        text: TextSpan(
          text: label,
          style: Theme.of(context).textTheme.titleMedium,
          children: required
              ? [TextSpan(text: ' *', style: TextStyle(color: Theme.of(context).colorScheme.error))]
              : null,
        ),
      ),
      const SizedBox(height: 8),
      TextFormField(
        initialValue: value,
        onChanged: onChanged,
        keyboardType: keyboardType,
        maxLines: maxLines,
        maxLength: maxLength,
        decoration: InputDecoration(
          hintText: hintText,
          errorText: errorText,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      const SizedBox(height: 16),
    ]);
  }
}