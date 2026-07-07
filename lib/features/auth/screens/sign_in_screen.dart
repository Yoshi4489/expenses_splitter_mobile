import 'package:expenses_splitter/core/widgets/custom_text_field.dart';
import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Grab the theme so the text matches Light/Dark mode perfectly
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: const DefaultAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0), // Slightly bumped up padding for modern feel
          child: Column(
            // CrossAxisAlignment.stretch forces the ElevatedButton to be full-width
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // 1. Themed Header
              Text(
                "Welcome Back!",
                style: textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),

              // 2. Themed Subtitle (slightly faded)
              Text(
                "Log in to SplitShare to continue managing your shared expenses.",
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 40),

              // 3. Your Custom Text Fields
              const CustomTextField(
                label: 'Email',
                hintText: 'john@example.com',
                prefixIcon: FaIcon(FontAwesomeIcons.solidEnvelope),
              ),
              const SizedBox(height: 20),

              const CustomTextField(
                label: 'Password',
                hintText: '••••••••',
                prefixIcon: FaIcon(FontAwesomeIcons.lock),
                isPassword: true,
              ),
              const SizedBox(height: 12),

              // 4. Forgot Password Button
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    // TODO: Route to Forgot Password
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.primary, // Matches your Teal theme
                    padding: EdgeInsets.zero,
                  ),
                  child: Text(
                    "Forgot Password?",
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 5. Submit Button (Automatically uses elevatedButtonTheme)
              ElevatedButton(
                onPressed: () {
                  // TODO: Trigger Supabase Auth Login
                },
                child: const Text("Log In"),
              ),
              const SizedBox(height: 32),

              // 6. Navigate to Sign Up
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Don't have an account? ",
                    style: textTheme.bodyMedium,
                  ),
                  GestureDetector(
                    onTap: () {
                      // TODO: Route to Sign Up Screen
                    },
                    child: Text(
                      "Sign Up",
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}