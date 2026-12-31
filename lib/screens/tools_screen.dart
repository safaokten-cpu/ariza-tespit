import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import 'calculators_screen.dart';
import 'reference_card_screen.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppStrings.t('tools_title')),
          bottom: TabBar(
            tabs: [
              Tab(icon: const Icon(Icons.calculate_outlined), text: AppStrings.t('tab_calculators')),
              Tab(icon: const Icon(Icons.developer_board_outlined), text: AppStrings.t('tab_reference')),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            CalculatorsView(),
            ReferenceCardView(),
          ],
        ),
      ),
    );
  }
}
