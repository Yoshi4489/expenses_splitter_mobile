import 'package:expenses_splitter/features/dashboard/widgets/balance_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_pay_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_receive_summary_card.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SplitShare'), elevation: 0),
      body: Column(
        children: [
          BalanceSummaryCard(),
          ToReceiveSummaryCard(),
          ToPaySummaryCard(),
        ],
      ),
    );
  }
}
