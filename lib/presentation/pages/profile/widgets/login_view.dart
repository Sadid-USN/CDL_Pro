import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/errors/error.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'auth_field.dart';
import 'remember_me_button.dart';

class LoginView extends StatelessWidget {
  const LoginView({
    super.key,
    required this.email,
    required this.password,
    required this.onSubmit,
  });
  final TextEditingController email, password;
  final VoidCallback onSubmit;

  Future<void> _reset(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final bloc = context.read<ProfileBloc>()..add(const ResetAuthError());
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => BlocProvider.value(
            value: bloc,
            child: _ResetDialog(email.text.trim(), (address) {
              if (context.mounted) email.text = address;
            }),
          ),
    );
    if (!bloc.isClosed) bloc.add(const ResetAuthError());
  }

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthField(AuthInput.email, email),
        AuthField(AuthInput.password, password, onSubmit: onSubmit),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            RememberMeButton(
              emailController: email,
              passwordController: password,
            ),
            StudyAction(
              onTap: () => _reset(context),
              child: Center(
                widthFactor: 1,
                child: Text(
                  context.tr(LocaleKeys.forgotPassword),
                  style: TextStyle(
                    inherit: false,
                    color: colors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}

class _ResetDialog extends HookWidget {
  const _ResetDialog(this.initialEmail, this.onSent);
  final String initialEmail;
  final ValueChanged<String> onSent;

  @override
  Widget build(BuildContext context) {
    final email = useTextEditingController(text: initialEmail);
    final form = useMemoized(GlobalKey<FormState>.new);
    final colors = StudyTheme.of(context);
    final bloc = context.watch<ProfileBloc>();
    final state = bloc.state;
    final error = state.errorMessage;
    void submit() {
      if (bloc.state.isLoading || form.currentState?.validate() != true) return;
      FocusScope.of(context).unfocus();
      bloc.add(RequestPasswordReset(email.text.trim()));
    }

    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (before, after) => !before.resetSent && after.resetSent,
      listener: (_, _) => onSent(email.text.trim()),
      child: PopScope(
        canPop: !state.isLoading,
        child: AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          scrollable: true,
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: colors.outline),
          ),
          icon: Center(
            child: Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: colors.panel(radius: 29, highlighted: true),
              child: StudyIcon(AppLogos.mail, colors.accent, size: 32),
            ),
          ),
          title: Text(
            context.tr(
              state.resetSent
                  ? LocaleKeys.authCheckEmail
                  : LocaleKeys.authResetTitle,
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.text,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          content:
              state.resetSent
                  ? _ResetConfirmation(address: email.text.trim())
                  : Form(
                    key: form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AbsorbPointer(
                          absorbing: state.isLoading,
                          child: AuthField(
                            AuthInput.email,
                            email,
                            onSubmit: submit,
                          ),
                        ),
                        if (error != null)
                          Semantics(
                            liveRegion: true,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                error == FirebaseAuthErrorType.unknown
                                    ? context.tr(LocaleKeys.authResetFailed)
                                    : FirebaseErrorHandler.getErrorKey(error),
                                style: TextStyle(
                                  color: colors.error,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                        if (state.isLoading)
                          const CdlProLoader.compact()
                        else ...[
                          StudyPrimaryButton(
                            title: context.tr(LocaleKeys.authSendReset),
                            onTap: submit,
                          ),
                          const SizedBox(height: 8),
                          StudyOutlineButton(
                            title: context.tr(LocaleKeys.cancel),
                            onTap: () => Navigator.pop(context),
                          ),
                        ],
                      ],
                    ),
                  ),
        ),
      ),
    );
  }
}

class _ResetConfirmation extends StatelessWidget {
  const _ResetConfirmation({required this.address});
  final String address;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            address,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.text,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr(LocaleKeys.authSent),
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, height: 1.4, fontSize: 15),
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 18),
            padding: const EdgeInsets.all(14),
            decoration: colors.panel(highlighted: true, radius: 15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StudyIcon(AppLogos.explanation, colors.accent, size: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    context.tr(LocaleKeys.authCheckSpam),
                    style: TextStyle(
                      color: colors.text,
                      height: 1.4,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          StudyPrimaryButton(
            title: context.tr(LocaleKeys.authUnderstood),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
