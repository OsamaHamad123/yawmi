import 'package:flutter/material.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/state_views.dart';

class RoadmapAreaPage extends StatelessWidget {
  const RoadmapAreaPage({super.key, required this.areaId});

  final String areaId;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(RoadmapStrings.title)),
        body: const EmptyView(),
      );
}
