import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:email_validator/email_validator.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

enum AuthInput { name, email, password, newPassword, repeat }

class AuthField extends HookWidget {
  const AuthField(
    this.type,
    this.controller, {
    super.key,
    this.match,
    this.onSubmit,
  });
  final AuthInput type;
  final TextEditingController controller;
  final TextEditingController? match;
  final VoidCallback? onSubmit;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final visible = useState(false);
    final secret = type != AuthInput.name && type != AuthInput.email;
    final label = context.tr(switch (type) {
      AuthInput.name => LocaleKeys.authName,
      AuthInput.email => LocaleKeys.enterEmail,
      AuthInput.repeat => LocaleKeys.authRepeat,
      _ => LocaleKeys.password,
    });
    final fill = switch (type) {
      AuthInput.name => AutofillHints.name,
      AuthInput.email => AutofillHints.email,
      AuthInput.password => AutofillHints.password,
      _ => AutofillHints.newPassword,
    };
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: TextStyle(
              inherit: false,
              fontSize: 14,
              color: colors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            autofillHints: [fill],
            textCapitalization:
                type == AuthInput.name
                    ? TextCapitalization.words
                    : TextCapitalization.none,
            keyboardType:
                secret
                    ? TextInputType.visiblePassword
                    : type == AuthInput.name
                    ? TextInputType.name
                    : TextInputType.emailAddress,
            obscureText: secret && !visible.value,
            enableSuggestions: !secret,
            autocorrect: false,
            textInputAction:
                onSubmit == null ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
            style: TextStyle(color: colors.text, fontSize: 16),
            cursorColor: colors.accent,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (raw) {
              final text = raw ?? '';
              if (type == AuthInput.name && text.trim().isEmpty) {
                return context.tr(LocaleKeys.authNameHint);
              }
              if (type == AuthInput.email &&
                  !EmailValidator.validate(text.trim())) {
                return context.tr(LocaleKeys.invalidEmail);
              }
              if (secret && text.isEmpty) {
                return context.tr(LocaleKeys.enterPassword);
              }
              if (type == AuthInput.newPassword && text.length < 6) {
                return context.tr(LocaleKeys.passwordTooShort);
              }
              if (type == AuthInput.repeat && text != match!.text) {
                return context.tr(LocaleKeys.authMismatch);
              }
              return null;
            },
            decoration: InputDecoration(
              hintText:
                  type == AuthInput.email
                      ? 'name@example.com'
                      : secret
                      ? '••••••••'
                      : context.tr(LocaleKeys.authNameHint),
              hintStyle: TextStyle(color: colors.muted, fontSize: 16),
              fillColor: colors.surface,
              filled: true,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              enabledBorder: border(colors.outline),
              focusedBorder: border(colors.accent),
              errorBorder: border(colors.error),
              focusedErrorBorder: border(colors.error),
              errorMaxLines: 3,
              errorStyle: TextStyle(color: colors.error),
              suffixIcon:
                  secret
                      ? StudyAction(
                        label: context.tr(
                          visible.value
                              ? LocaleKeys.authHide
                              : LocaleKeys.authShow,
                        ),
                        onTap: () => visible.value = !visible.value,
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: StudyIcon(
                            AppLogos.gallery,
                            visible.value ? colors.accent : colors.muted,
                            size: 22,
                          ),
                        ),
                      )
                      : Padding(
                        padding: const EdgeInsets.all(13),
                        child: StudyIcon(
                          type == AuthInput.name
                              ? AppLogos.profile
                              : AppLogos.mail,
                          colors.muted,
                          size: 22,
                        ),
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
