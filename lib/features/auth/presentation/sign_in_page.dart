import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/widgets/yawmi_mark.dart';
import 'auth_cubit.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => AuthCubit(sl()), child: const _SignInView());
}

class _SignInView extends StatefulWidget {
  const _SignInView();

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => context.read<AuthCubit>().submit(email: _email.text, password: _password.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.all(context.ds.space.x6),
            child: BlocBuilder<AuthCubit, AuthFormState>(
              builder: (context, state) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // TODO(WS-H): swap for DaabMark once the design system ships it.
                    const Center(child: YawmiMark(size: 72, sunHeight: 0.7)),
                    const DsGap(DsSpace.x4),
                    Text(
                      S.signInTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const DsGap(DsSpace.x2),
                    Text(
                      S.signInSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const DsGap(DsSpace.x6),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      enabled: !state.submitting,
                      textDirection: TextDirection.ltr,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: S.email),
                    ),
                    const DsGap(DsSpace.x3),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      enabled: !state.submitting,
                      textDirection: TextDirection.ltr,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(labelText: S.password),
                    ),
                    if (state.error != null || state.info != null) ...[
                      const DsGap(DsSpace.x3),
                      Text(
                        state.error ?? state.info!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: state.error != null
                              ? theme.colorScheme.error
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ],
                    const DsGap(DsSpace.x5),
                    FilledButton(
                      onPressed: state.submitting ? null : _submit,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                      child: state.submitting
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text(S.signIn),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
