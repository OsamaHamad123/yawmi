import 'package:flutter/material.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/state_views.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(StatsStrings.title)),
        body: const EmptyView(),
      );
}
