import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/widgets/state_views.dart';
import '../settings_cubit.dart';

/// USD → EGP rate. Saved on submit or via the check button (not on every
/// keystroke, so half-typed numbers like "5" never hit the server).
class MoneySection extends StatefulWidget {
  const MoneySection({super.key, required this.rate});

  final double? rate;

  @override
  State<MoneySection> createState() => _MoneySectionState();
}

class _MoneySectionState extends State<MoneySection> {
  late final _controller = TextEditingController(text: _format(widget.rate));
  String? _error;

  static String _format(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    if (value == null || value <= 0) {
      setState(() => _error = SettingsStrings.invalidRate);
      return;
    }
    setState(() => _error = null);
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    await context.read<SettingsCubit>().setUsdRate(value);
    messenger.showSnackBar(const SnackBar(content: Text(SettingsStrings.rateSaved)));
  }

  @override
  Widget build(BuildContext context) => SectionCard(
        title: SettingsStrings.moneySection,
        child: TextField(
          controller: _controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: SettingsStrings.usdRate,
            hintText: SettingsStrings.usdRateHint,
            errorText: _error,
            prefixIcon: const Icon(Icons.currency_exchange),
            suffixIcon: IconButton(
              tooltip: S.save,
              icon: const Icon(Icons.check),
              onPressed: _save,
            ),
          ),
        ),
      );
}
