import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../providers/auth_provider.dart';

/// Real accounts only: the server rules require a verified email before
/// anyone can post, chat or make a deal. This stops fake/bot accounts.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.refreshVerification();
    if (!mounted) return;
    setState(() => _checking = false);
    if (ok) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } else {
      showMsg(context, 'لسه ماتأكدش، افتح الرابط في بريدك وارجع هنا');
    }
  }

  Future<void> _resend() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.resendVerification();
    if (!mounted) return;
    showMsg(context,
        ok ? 'تم إرسال رسالة التأكيد' : (auth.error ?? 'تعذر الإرسال'));
  }

  Future<void> _logout() async {
    final nav = Navigator.of(context);
    await context.read<AuthProvider>().logout();
    nav.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.mark_email_unread_outlined,
                    size: 72, color: AppColors.teal),
                const SizedBox(height: 18),
                const Text('أكّد بريدك الإلكتروني',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(
                  'بعتنالك رسالة على ${auth.user?.email ?? ''}\n'
                  'افتح الرابط اللي فيها وبعدين اضغط "تأكدت".',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 28),
                BusyButton(
                    label: 'تأكدت', busy: _checking, onPressed: _check),
                TextButton(
                    onPressed: auth.loading ? null : _resend,
                    child: const Text('إعادة إرسال الرسالة')),
                TextButton(
                    onPressed: _logout, child: const Text('تسجيل الخروج')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
