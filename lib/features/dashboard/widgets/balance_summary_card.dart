import 'package:flutter/material.dart';

class BalanceSummaryCard extends StatelessWidget {
  const BalanceSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. Grab the current theme from the context
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0), // Added padding for breathing room
      decoration: BoxDecoration(
        color:
            colorScheme.surface, // Uses White in Light mode, Slate in Dark mode
        borderRadius: BorderRadius.circular(
          12,
        ), // Rounded corners matching your design system
        boxShadow: [
          // A soft shadow to lift it off the background
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // 2. Use the Headline typography for the title
          Text("Total balance", style: textTheme.titleLarge),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // 3. Positive Money: Uses your Primary Teal color
              Text(
                "You are owed\n\$120.00", // Added dummy amount to visualize
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              // 4. Negative Money: Uses your Tertiary Rose/Red (Error) color
              Text(
                "You owe\n\$45.00", // Added dummy amount to visualize
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
