import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

/// Makes sure the user has a saved phone number before a deal starts.
/// The number is private: the other side only sees it after the deal unlocks.
/// Returns true if a phone is available afterwards.
Future<bool> ensurePhone(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  if (await auth.myPhone() != null) return true;
  if (!context.mounted) return false;

  final ctrl = TextEditingController();
  final form = GlobalKey<FormState>();
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('رقم موبايلك'),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'هيظهر للطرف التاني بس بعد ما الاتفاق يتأكد ويتدفع.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: ctrl,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: '01XXXXXXXXX'),
              validator: Validators.egPhone,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء')),
        TextButton(
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            try {
              await auth.savePhone(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx, true);
            } catch (_) {
              if (ctx.mounted) Navigator.pop(ctx, false);
            }
          },
          child: const Text('حفظ'),
        ),
      ],
    ),
  );
  return saved == true;
}
