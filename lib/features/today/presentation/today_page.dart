import 'package:flutter/material.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/state_views.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(TodayStrings.title)),
        body: const EmptyView(),
      );
}
