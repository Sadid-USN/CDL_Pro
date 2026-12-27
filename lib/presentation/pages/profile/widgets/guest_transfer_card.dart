import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/guest_transfer_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class GuestTransferCard extends StatelessWidget {
  const GuestTransferCard({super.key});
  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<GuestTransferCubit>();
    final state = cubit.state;
    if (state == GuestTransfer.hidden) return const SizedBox.shrink();
    final colors = StudyTheme.of(context);
    final message = switch (state) {
      GuestTransfer.done => LocaleKeys.guestMoved,
      GuestTransfer.conflict => LocaleKeys.guestConflict,
      GuestTransfer.failed => LocaleKeys.guestFailed,
      _ => LocaleKeys.guestMoveBody,
    };
    final offer = state == GuestTransfer.offer || state == GuestTransfer.failed;
    return Container(
      decoration: colors.panel(highlighted: true),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (offer) ...[
            Text(
              context.tr(LocaleKeys.guestMoveTitle),
              style: TextStyle(
                inherit: false,
                color: colors.text,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (state == GuestTransfer.transferring)
            const Center(child: CdlProLoader())
          else
            Text(
              context.tr(message),
              style: TextStyle(
                inherit: false,
                color: colors.muted,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          if (offer) ...[
            const SizedBox(height: 14),
            StudyPrimaryButton(
              title: context.tr(
                state == GuestTransfer.failed
                    ? LocaleKeys.catalogRetry
                    : LocaleKeys.guestMove,
              ),
              onTap: cubit.accept,
            ),
            StudyAction(
              onTap: cubit.dismiss,
              child: Center(
                child: Text(
                  context.tr(LocaleKeys.guestLater),
                  style: TextStyle(
                    inherit: false,
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
