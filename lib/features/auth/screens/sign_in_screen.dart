import 'package:expenses_splitter/core/widgets/custom_text_field.dart';
import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DefaultAppBar(),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Welcome Back!"),
              Text(
                "Log in to SplitShare to continue managing your shared expenses.",
              ),
              const SizedBox(height: 24),
              CustomTextField(
                label: 'Email',
                hintText: 'john@example.com',
                prefixIcon: const FaIcon(FontAwesomeIcons.solidEnvelope),
              ),
              const SizedBox(height: 20,),
              CustomTextField(
                label: 'Password',
                hintText: '••••••••',
                prefixIcon: const FaIcon(FontAwesomeIcons.lock),
                isPassword: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
