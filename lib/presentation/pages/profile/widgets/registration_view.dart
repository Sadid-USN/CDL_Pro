import 'package:flutter/widgets.dart';
import 'auth_field.dart';

class RegistrationView extends StatelessWidget {
  const RegistrationView({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.repeat,
    required this.onSubmit,
  });
  final TextEditingController name, email, password, repeat;
  final VoidCallback onSubmit;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      AuthField(AuthInput.name, name),
      AuthField(AuthInput.email, email),
      AuthField(AuthInput.newPassword, password),
      AuthField(AuthInput.repeat, repeat, match: password, onSubmit: onSubmit),
      const SizedBox(height: 22),
    ],
  );
}
