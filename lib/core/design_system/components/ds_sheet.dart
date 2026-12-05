import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'ds_motion.dart';
import 'ds_section_title.dart';

/// Opens a bottom sheet in the Daab style: drag handle, 28dp top radius,
/// surface color, 320 ms (reduced-motion aware), keyboard-safe, scrollable
/// when the content (or text scale) is taller than the screen.
///
/// The caller's text direction is re-applied inside the sheet so it stays
/// RTL even if the app sets Directionality below the Navigator.
Future<T?> showDsSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  Widget? titleTrailing,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  final ds = context.ds;
  final dir = Directionality.of(context);
  final duration = context.motionSlow;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    // DsSheetFrame draws its own handle; the theme's would make two.
    showDragHandle: false,
    backgroundColor: ds.colors.surface,
    shape: RoundedRectangleBorder(borderRadius: ds.radii.sheetBorder),
    sheetAnimationStyle: AnimationStyle(
      duration: duration,
      reverseDuration: duration,
    ),
    builder: (ctx) => Directionality(
      textDirection: dir,
      child: DsSheetFrame(
        title: title,
        titleTrailing: titleTrailing,
        child: builder(ctx),
      ),
    ),
  );
}

/// The inside of a DS sheet: handle, optional title row, scrollable body,
/// bottom padding for the keyboard and the system nav bar. Exposed so the
/// gallery and goldens can render a sheet without a route.
class DsSheetFrame extends StatelessWidget {
  const DsSheetFrame({
    super.key,
    required this.child,
    this.title,
    this.titleTrailing,
  });

  final Widget child;
  final String? title;
  final Widget? titleTrailing;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: ds.space.x3),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ds.colors.outline,
                      borderRadius: BorderRadius.circular(ds.radii.pill),
                    ),
                  ),
                ),
              ),
            ),
            if (title != null)
              Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: ds.space.x5,
                ),
                child: DsSectionTitle(title!, trailing: titleTrailing),
              ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  ds.space.x5,
                  ds.space.x3,
                  ds.space.x5,
                  ds.space.x5,
                ),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
