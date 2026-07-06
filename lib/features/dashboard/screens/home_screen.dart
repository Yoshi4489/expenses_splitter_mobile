import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/dashboard/widgets/balance_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_pay_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_receive_summary_card.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DefaultAppBar(),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            BalanceSummaryCard(),
            SizedBox(height: 16),
            ToReceiveSummaryCard(),
            SizedBox(height: 16),
            ToPaySummaryCard(),
          ],
        ),
      ),
    );
  }
}
