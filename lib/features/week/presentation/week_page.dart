import 'package:flutter/material.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/state_views.dart';

class WeekPage extends StatelessWidget {
  const WeekPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(WeekStrings.title)),
        body: const EmptyView(),
      );
}
