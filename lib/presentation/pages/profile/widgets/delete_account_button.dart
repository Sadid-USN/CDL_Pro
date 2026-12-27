import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';

import 'package:cdl_pro/core/errors/error.dart';
import 'package:flutter/material.dart';

class DeleteAccountButton extends StatelessWidget {
  const DeleteAccountButton({super.key, required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final error = context.select((ProfileBloc b) => b.state.errorMessage);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              context.tr(
                error == FirebaseAuthErrorType.requiresRecentLogin
                    ? LocaleKeys.authReLogin
                    : LocaleKeys.authDeleteError,
              ),
              style: TextStyle(color: colors.error),
              textAlign: TextAlign.center,
            ),
          ),
        StudyAction(
          onTap: () => _confirmDeletion(context),
          child: Center(
            child: Text(
              context.tr(LocaleKeys.accountRemove),
              textAlign: TextAlign.center,
              style: TextStyle(
                inherit: false,
                color: colors.error,
                fontSize: 13,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDeletion(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (confirmed != true || !context.mounted) return;
    final bloc = context.read<ProfileBloc>();
    if (bloc.state.signedInUser?.uid == uid) bloc.add(DeleteAccount());
  }
}

class _DeleteAccountDialog extends StatelessWidget {
  const _DeleteAccountDialog();
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        decoration: colors.panel(radius: 26),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.error.withValues(alpha: .13),
                  border: Border.all(color: colors.error.withValues(alpha: .3)),
                ),
                child: StudyIcon(AppLogos.explanation, colors.error, size: 36),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  context.tr(LocaleKeys.accountRemove),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    inherit: false,
                    color: colors.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                context.tr(LocaleKeys.deleteAccountAlert),
                textAlign: TextAlign.center,
                style: TextStyle(
                  inherit: false,
                  color: colors.muted,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              StudyAction(
                onTap: () => Navigator.pop(context, true),
                decoration: BoxDecoration(
                  color: colors.error.withValues(alpha: .13),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.error.withValues(alpha: .4)),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      context.tr(LocaleKeys.delete),
                      style: TextStyle(
                        inherit: false,
                        fontWeight: FontWeight.w800,
                        color: colors.error,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              StudyOutlineButton(
                title: context.tr(LocaleKeys.cancel),
                onTap: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
