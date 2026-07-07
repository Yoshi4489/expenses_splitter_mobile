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
      appBar: const DefaultAppBar(),
      // 1. Replaced the invalid 'widget(' with 'SafeArea('
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: const [
              BalanceSummaryCard(),
              SizedBox(height: 16),

              // 2. Wrap these cards in Expanded!
              // This tells Flutter: "Stretch this to fill the rest of the page"
              Expanded(
                child: ToReceiveSummaryCard(),
              ),
              SizedBox(height: 16),

              // 3. Wrapping the second one in Expanded splits the remaining screen 50/50
              Expanded(
                child: ToPaySummaryCard(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}