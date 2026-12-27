import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

extension UserPresentation on User {
  String get profileName {
    final name = displayName?.trim() ?? '';
    return name.isNotEmpty ? name : email?.split('@').first.trim() ?? '';
  }

  String get initials {
    final parts = profileName.split(RegExp(r'\s+')).where((v) => v.isNotEmpty);
    if (parts.isEmpty) return '?';
    return [
      parts.first,
      if (parts.length > 1) parts.last,
    ].map((v) => v.characters.first).join().toUpperCase();
  }
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, required this.size});
  final User user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final url = user.photoURL?.trim() ?? '';
    final uri = Uri.tryParse(url);
    final fallback = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          user.initials,
          style: TextStyle(
            inherit: false,
            color: colors.accent,
            fontSize: size * .38,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.accent.withValues(alpha: .13),
          border: Border.all(color: colors.accent.withValues(alpha: .4)),
        ),
        child:
            uri == null || uri.scheme != 'https' || uri.host.isEmpty
                ? fallback
                : Image.network(
                  url,
                  key: ValueKey(user.uid),
                  fit: BoxFit.cover,
                  cacheWidth:
                      (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
                  frameBuilder:
                      (_, child, frame, sync) =>
                          sync || frame != null ? child : fallback,
                  errorBuilder: (_, __, ___) => fallback,
                ),
      ),
    );
  }
}
