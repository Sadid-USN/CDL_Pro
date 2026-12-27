import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/errors/error.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/presentation/blocs/auth_form_cubit.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../../home/quiz/widgets/catalog_header.dart';
import 'login_view.dart';
import 'registration_view.dart';
import 'social_sign_in.dart';

class AuthForm extends HookWidget {
  const AuthForm({super.key, required this.state, required this.onBack});
  final ProfileState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ProfileBloc>();
    final forms = context.watch<AuthFormCubit>();
    final register = forms.state == AuthView.registration;
    final colors = StudyTheme.of(context);
    final form = useMemoized(GlobalKey<FormState>.new, [register]);
    final email = useTextEditingController();
    final password = useTextEditingController(keys: [register]);
    final name = useTextEditingController(keys: [register]);
    final repeat = useTextEditingController(keys: [register]);
    final scroll = useScrollController(
      keys: [register],
      keepScrollOffset: false,
    );
    useEffect(() {
      if (state.rememberMe && !register && email.text.isEmpty) {
        email.text = bloc.getSavedEmail() ?? '';
        password.text = bloc.getSavedPassword() ?? '';
      }
      return null;
    }, [bloc]);
    void submit() {
      if (state.isLoading || form.currentState?.validate() != true) return;
      FocusScope.of(context).unfocus();
      bloc.add(
        register
            ? SignUpWithEmailAndPassword(
              email.text.trim(),
              password.text,
              name: name.text.trim(),
            )
            : SignInWithEmailAndPassword(email.text.trim(), password.text),
      );
    }

    void change() {
      FocusScope.of(context).unfocus();
      bloc.add(const ResetAuthError());
      if (register) {
        forms.back();
      } else {
        forms.register();
      }
    }

    final error =
        ModalRoute.isCurrentOf(context) == false ? null : state.errorMessage;
    useEffect(() {
      if (error != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted || !scroll.hasClients) return;
          if (MediaQuery.disableAnimationsOf(context)) {
            scroll.jumpTo(0);
          } else {
            scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            );
          }
        });
      }
      return null;
    }, [error]);
    final content = AutofillGroup(
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Welcome(register: register),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    FirebaseErrorHandler.getErrorKey(
                      error,
                      email: email.text.trim(),
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      inherit: false,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: colors.error,
                    ),
                  ),
                ),
              ),
            if (register)
              RegistrationView(
                name: name,
                email: email,
                password: password,
                repeat: repeat,
                onSubmit: submit,
              )
            else
              LoginView(email: email, password: password, onSubmit: submit),
            if (state.isLoading)
              const Center(child: CdlProLoader.compact())
            else
              StudyPrimaryButton(
                title: context.tr(
                  register ? LocaleKeys.authCreateAction : LocaleKeys.signIn,
                ),
                onTap: submit,
              ),
            StudyAction(
              onTap: change,
              child: Center(
                child: Text(
                  context.tr(
                    register
                        ? LocaleKeys.authToLogin
                        : LocaleKeys.authToRegister,
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    inherit: false,
                    color: colors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            if (!register) ...[
              const SocialSignIn(),
              const SizedBox(height: 6),
              StudyAction(
                onTap: onBack,
                child: Center(
                  child: Text(
                    context.tr(LocaleKeys.authGuest),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      inherit: false,
                      color: colors.muted,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return SafeArea(
      bottom: false,
      child: AbsorbPointer(
        absorbing: state.isLoading,
        child: Column(
          children: [
            CatalogHeader(
              title: context.tr(
                register ? LocaleKeys.signUp : LocaleKeys.login,
              ),
              onBack: register ? change : onBack,
            ),
            Expanded(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(forms.state),
                tween: Tween(begin: 0, end: 1),
                duration:
                    MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                builder:
                    (context, value, child) => Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 10 * (1 - value)),
                        child: child,
                      ),
                    ),
                child: SingleChildScrollView(
                  controller: scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 510),
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.register});
  final bool register;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final compact =
        MediaQuery.sizeOf(context).height < 740 ||
        MediaQuery.viewInsetsOf(context).bottom > 0;
    final size = compact ? 56.0 : 82.0;
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: colors.panel(radius: size / 2, highlighted: true),
          child: StudyIcon(AppLogos.profile, colors.accent, size: size * .55),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(register ? LocaleKeys.authCreate : LocaleKeys.authWelcome),
          textAlign: TextAlign.center,
          style: TextStyle(
            inherit: false,
            color: colors.text,
            fontSize: compact ? 23 : 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          context.tr(LocaleKeys.authSync),
          textAlign: TextAlign.center,
          style: TextStyle(inherit: false, color: colors.muted, fontSize: 14),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
