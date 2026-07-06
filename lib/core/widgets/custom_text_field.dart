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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The Label
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF163E5E), // Dark slate/blue color from the image
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),

        // The Input Field
        TextFormField(
          controller: widget.controller,
          obscureText: _obscureText,
          style: const TextStyle(
            color: Color(0xFF163E5E),
            fontSize: 16,
          ),
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: const TextStyle(
              color: Color(0xFF7A93A6), // Muted greyish-blue hint color
              fontSize: 16,
            ),

            // The Prefix Icon
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 12.0, right: 8.0),
              child: IconTheme(
                data: const IconThemeData(
                  color: Color(0xFF537A7A), // Dark teal tone matching the image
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
                color: const Color(0xFF7A93A6),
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
              borderSide: const BorderSide(
                color: Color(0xFF9EB5AA), // Sage green/teal border color
                width: 1.0,
              ),
            ),

            // Border when the user taps on the field
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(
                color: Color(0xFF537A7A), // Slightly darker teal on focus
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}