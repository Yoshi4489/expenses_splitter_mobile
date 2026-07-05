import 'package:flutter/material.dart';

class ToPaySummaryCard extends StatelessWidget {
  const ToPaySummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: double.infinity,
        color: Colors.red.shade50,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                "Groups that you owe",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            // Scrollable list for this section
            Expanded(
              child: ListView(
                children: const [
                  // Example data
                  ListTile(
                    leading: Icon(Icons.home),
                    title: Text("Roommates"),
                    trailing: Text(
                      "\$20.00",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
