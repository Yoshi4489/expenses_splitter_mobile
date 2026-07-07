import 'package:flutter/material.dart';

class CustomTextField extends StatefulWidget {
  final String label;
  final String hintText;
  final Widget prefixIcon;
  final TextEditingController? controller;
  final bool isPassword;

  const CustomTextField({
    super.key,
    required this.label,
    required this.hintText,
    required this.prefixIcon,
    this.controller,
    this.isPassword = false, // Defaults to false for normal fields
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    // If it's a password field, start by hiding the text
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    // 1. Grab the current theme (Light or Dark mode)
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The Label
        Text(
          widget.label,
          // 2. Dynamic text styling using the theme's font
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),

        // The Input Field
        TextFormField(
          controller: widget.controller,
          obscureText: _obscureText,
          style: textTheme.bodyLarge, // Standard text sizing

          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurface.withOpacity(0.5), // Faded hint text
            ),

            // The Prefix Icon
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 12.0, right: 8.0),
              child: IconTheme(
                data: IconThemeData(
                  color: colorScheme.primary, // Uses your Teal primary color
                  size: 22,
                ),
                child: widget.prefixIcon,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),

            // The Suffix Icon (Eye icon for passwords)
            suffixIcon: widget.isPassword
                ? IconButton(
              icon: Icon(
                _obscureText ? Icons.visibility_off : Icons.visibility,
                color: colorScheme.onSurface.withOpacity(0.5),
                size: 20,
              ),
              onPressed: () {
                setState(() {
                  _obscureText = !_obscureText;
                });
              },
            )
                : null, // No icon for normal text fields

            // Padding inside the field
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16.0,
              horizontal: 16.0,
            ),

            // Border when the field is NOT focused
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(
                color: colorScheme.onSurface.withOpacity(0.2), // Subtle border
                width: 1.0,
              ),
            ),

            // Border when the user taps on the field
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(
                color: colorScheme.primary, // Highlights Teal when typing
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}