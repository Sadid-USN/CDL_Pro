import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/extensions/my_product_extension.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../../home_card_shine.dart';
import '../category_labels.dart';
import 'premium_badge.dart';

class PremiumBottomSheet extends HookWidget {
  const PremiumBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    final bloc = context.read<PurchaseBloc>();
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (_) => BlocProvider.value(
            value: bloc,
            child: const PremiumBottomSheet(),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final selected = useState<MyProduct?>(null);
    final shine = useAnimationController(
      duration: const Duration(milliseconds: 1800),
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    useEffect(() {
      if (reduced) {
        shine.value = 1;
      } else {
        shine.forward(from: 0);
      }
      return null;
    }, [reduced, shine]);
    final bloc = context.watch<PurchaseBloc>();
    final prices = useFuture(useMemoized(bloc.loadPrices, [bloc]));
    final busy = bloc.state is PremiumLoading;
    final unavailable =
        prices.connectionState == ConnectionState.done &&
        (prices.data?.isEmpty ?? true);
    final plan = selected.value;
    final price = plan == null ? null : prices.data?[plan.productId];
    final text = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize: 16,
      height: 1.25,
      fontWeight: FontWeight.w700,
    );
    return BlocListener<PurchaseBloc, PurchaseState>(
      listenWhen: (_, state) => state.isPremium,
      listener: (context, state) {
        if (ModalRoute.isCurrentOf(context) == true) Navigator.pop(context);
      },
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .94,
          maxWidth: 560,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    height: 4,
                    width: 42,
                    decoration: BoxDecoration(
                      color: colors.outline,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const _PremiumHeader(),
                const SizedBox(height: 14),
                for (final product in bloc.offeredPlans)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _PlanCard(
                      product: product,
                      price: prices.data?[product.productId] ?? '—',
                      selected: plan == product,
                      shine: shine,
                      onTap:
                          busy || prices.data?[product.productId] == null
                              ? null
                              : () => selected.value = product,
                    ),
                  ),
                Text(
                  context.tr(LocaleKeys.subscriptionAutoRenew),
                  textAlign: TextAlign.center,
                  style: text.copyWith(
                    color: colors.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (bloc.state is EmptyRestore)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      context.tr(LocaleKeys.premiumRestoreEmpty),
                      textAlign: TextAlign.center,
                      style: text.copyWith(color: colors.muted),
                    ),
                  ),
                if (bloc.state is PurchaseFailure ||
                    (unavailable && bloc.state is! EmptyRestore))
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      context.tr(LocaleKeys.premiumRequestError),
                      textAlign: TextAlign.center,
                      style: text.copyWith(color: colors.error),
                    ),
                  ),
                const SizedBox(height: 12),
                if (busy)
                  const Center(child: CdlProLoader(size: 48))
                else
                  StudyPrimaryButton(
                    title: [
                      context.tr(LocaleKeys.purchasePremium),
                      if (price != null) price,
                    ].join(' · '),
                    onTap:
                        plan == null || price == null
                            ? null
                            : () => bloc.add(
                              BuySubscriptionProduct(
                                plan.productId,
                                displayedPrice: price,
                              ),
                            ),
                  ),
                StudyAction(
                  onTap: busy ? null : () => bloc.add(RestorePurchase()),
                  child: Center(
                    child: Text(
                      context.tr(LocaleKeys.restorePurchases),
                      textAlign: TextAlign.center,
                      style: text.copyWith(
                        color: busy ? colors.muted : colors.accent,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PremiumHeader extends StatelessWidget {
  const _PremiumHeader();

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return DecoratedBox(
      decoration: colors.panel(gradient: colors.hero, radius: 22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 16),
        child: Column(
          children: [
            Row(
              children: [
                const PremiumBadge(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr(
                      LocaleKeys.premiumCategories,
                      args: [categoryLabels.length.toString()],
                    ),
                    style: TextStyle(
                      inherit: false,
                      color: colors.text,
                      fontSize: 19,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                StudyAction(
                  label: MaterialLocalizations.of(context).closeButtonTooltip,
                  onTap: () => Navigator.pop(context),
                  child: Center(
                    child: StudyIcon(AppLogos.close, colors.muted, size: 22),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, bounds) {
                final single =
                    bounds.maxWidth < 290 ||
                    MediaQuery.textScalerOf(context).scale(14) > 18;
                return Wrap(
                  spacing: 8,
                  runSpacing: 9,
                  children: [
                    for (final (label, icon) in categoryLabels.values)
                      SizedBox(
                        width:
                            single
                                ? bounds.maxWidth
                                : (bounds.maxWidth - 8) / 2,
                        child: Row(
                          children: [
                            StudyIcon(icon, colors.accent, size: 20),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                context.tr(label),
                                style: TextStyle(
                                  inherit: false,
                                  color: colors.text,
                                  fontSize: 13.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.product,
    required this.price,
    required this.selected,
    required this.onTap,
    required this.shine,
  });
  final MyProduct product;
  final String price;
  final bool selected;
  final VoidCallback? onTap;
  final Animation<double> shine;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final ribbon = switch (product) {
      MyProduct.monthly => LocaleKeys.mostPopularBadge,
      MyProduct.yearly => LocaleKeys.bestValueBadge,
      _ => null,
    };
    final text = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize: 17,
      fontWeight: FontWeight.w700,
    );
    return StudyAction(
      onTap: onTap,
      selected: selected,
      decoration: colors
          .panel(radius: 16, highlighted: selected)
          .copyWith(
            border:
                selected ? Border.all(color: colors.accent, width: 1.5) : null,
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ribbon != null)
            ClipPath(
              clipper: const _RibbonClipper(),
              child: HomeCardShine(
                animation: shine,
                index: product == MyProduct.monthly ? 0 : 2,
                tint: Colors.white,
                radius: BorderRadius.zero,
                child: Container(
                  decoration: const BoxDecoration(gradient: StudyTheme.action),
                  padding: const EdgeInsets.fromLTRB(16, 5, 22, 4),
                  child: Text(
                    context.tr(ribbon),
                    style: text.copyWith(
                      color: StudyTheme.buttonText,
                      fontSize: 11,
                      letterSpacing: .6,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(14, ribbon == null ? 14 : 8, 16, 13),
            child: Row(
              children: [
                Container(
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? colors.accent : null,
                    border: Border.all(
                      color: selected ? colors.accent : colors.muted,
                      width: 1.5,
                    ),
                  ),
                  child:
                      selected
                          ? StudyIcon(
                            AppLogos.check,
                            colors.background,
                            size: 18,
                          )
                          : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(context.tr(product.titleKey), style: text),
                      Text(
                        price,
                        style: text.copyWith(
                          fontWeight: FontWeight.w800,
                          color: selected ? colors.accent : colors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RibbonClipper extends CustomClipper<Path> {
  const _RibbonClipper();
  @override
  Path getClip(Size size) =>
      Path()
        ..moveTo(0, 16)
        ..quadraticBezierTo(0, 0, 16, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width - 9, size.height / 2)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
  @override
  bool shouldReclip(_RibbonClipper oldClipper) => false;
}
