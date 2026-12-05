import 'package:flutter/material.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/state_views.dart';

class MoneyPage extends StatelessWidget {
  const MoneyPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(MoneyStrings.title)),
        body: const EmptyView(),
      );
}
