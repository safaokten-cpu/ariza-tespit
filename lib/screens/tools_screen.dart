import 'package:flutter/material.dart';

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
          title: const Text('Saha Araçları'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.calculate_outlined), text: 'Hesaplayıcılar'),
              Tab(icon: Icon(Icons.developer_board_outlined), text: 'Cep Kartı'),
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
