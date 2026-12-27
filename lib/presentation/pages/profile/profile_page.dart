import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/presentation/blocs/account_navigation.dart';
import 'package:cdl_pro/presentation/blocs/auth_form_cubit.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../home/main_tab.dart';
import 'widgets/auth_form.dart';
import 'widgets/profile_view.dart';

@RoutePage()
class ProfilePage extends HookWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final forms = context.read<AuthFormCubit>();
    useEffect(() {
      if (context.routeData.queryParams.optString('register') == 'true' &&
          context.read<ProfileBloc>().state.signedInUser == null) {
        forms.register();
      }
      return null;
    }, [forms]);
    void back() {
      FocusScope.of(context).unfocus();
      final tabs = context.tabsRouter;
      final previous = tabs.previousIndex;
      tabs.setActiveIndex(
        previous == null || previous == MainTab.profile.index
            ? MainTab.home.index
            : previous,
      );
    }

    return BlocConsumer<ProfileBloc, ProfileState>(
      listenWhen: (a, b) => a.signedInUser?.uid != b.signedInUser?.uid,
      listener: (context, state) {
        forms.back();
        context.read<AccountNavigation>().back();
      },
      builder: (context, state) {
        final user = state.signedInUser;
        if (user == null) return AuthForm(state: state, onBack: back);
        if (state.isLoading) return const Center(child: CdlProLoader());
        return ProfileView(user: user, onBack: back);
      },
    );
  }
}
