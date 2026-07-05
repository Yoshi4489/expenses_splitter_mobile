import 'package:flutter/material.dart';

class ToReceiveSummaryCard extends StatelessWidget {
  const ToReceiveSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: double.infinity,
        color: Colors.green.shade50,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                "Groups that owe you",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            Expanded(
              child: ListView(
                children: const [
                  // Example data
                  ListTile(
                    leading: Icon(Icons.group),
                    title: Text("Hua Hin Trip"),
                    trailing: Text(
                      "\$50.00",
                      style: TextStyle(color: Colors.green),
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
