import 'package:flutter/material.dart';

class ToPaySummaryCard extends StatelessWidget {
  const ToPaySummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. Grab the current theme
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: colorScheme.surface, // Dynamic white/slate background
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start, // Aligns header to the left
        children: [
          Text(
            "Groups that you owe",
            style: textTheme.titleMedium, // Dynamic typography
          ),
          const SizedBox(height: 12),

          // 2. Expanded stays here so the ListView can scroll within the card
          Expanded(
            child: ListView(
              children: [
                // Example data
                ListTile(
                  contentPadding:
                      EdgeInsets.zero, // Aligns flush with the title
                  leading: CircleAvatar(
                    // Gives the icon a nice tinted background using your Tertiary color
                    backgroundColor: colorScheme.error.withValues(alpha: 0.15),
                    child: Icon(Icons.home, color: colorScheme.error),
                  ),
                  title: Text(
                    "Roommates",
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Text(
                    "\$20.00",
                    style: textTheme.bodyLarge?.copyWith(
                      color:
                          colorScheme.error, // Uses your red/rose theme color
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
