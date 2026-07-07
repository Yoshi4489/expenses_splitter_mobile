import 'package:expenses_splitter/core/widgets/custom_text_field.dart';
import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: DefaultAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                Text("Create Account", style: textTheme.headlineLarge),
                const SizedBox(height: 8),
                Text(
                  'Join SplitShare to easily manage shared expenses with friends.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 40),
                CustomTextField(
                  label: "Full name",
                  hintText: "John Doe",
                  prefixIcon: FaIcon(FontAwesomeIcons.person),
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  label: "Email",
                  hintText: "example@mail.com",
                  prefixIcon: FaIcon(FontAwesomeIcons.envelope),
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  label: "Password",
                  hintText: "••••••••",
                  prefixIcon: FaIcon(FontAwesomeIcons.lock),
                  isPassword: true,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    // TODO Later
                  },
                  child: Text("Sign Up"),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Already have an account?"),
                    TextButton(
                      onPressed: () {
                        GoRouter.of(context).pushNamed("sign-in");
                      },
                      child: const Text(
                        "Sign In",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
