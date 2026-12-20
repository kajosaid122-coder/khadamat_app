import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/storage/onboarding_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../providers/auth_provider.dart';

class _Page {
  final IconData icon;
  final Color accent;
  final String title;
  final String body;
  const _Page(this.icon, this.accent, this.title, this.body);
}

class OnboardingScreen extends StatefulWidget {
  final VoidCallback? onFinish;

  const OnboardingScreen({super.key, this.onFinish});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  late final List<_Page> _pages = [
    const _Page(
      Icons.handyman_rounded,
      AppColors.teal,
      'كل اللي محتاجه في مكان واحد',
      'أجّر معدات كهربا ونجارة وغيرها، أو اطلب صنايعي (سباك، كهربائي، نجار، '
          'فني تكييف...) بسهولة من موبايلك.',
    ),
    _Page(
      Icons.verified_user_rounded,
      AppColors.orange,
      'اتفق بنفسك وبأمان',
      'اتكلموا واتفقوا على السعر في الشات. عمولة ${Money.ratePercent()} بس '
          'على كل طرف، وبعد الدفع بيظهرلكم رقم بعض. '
          'الدفع عبر إنستا باي أو المحفظة الإلكترونية.',
    ),
  ];

  bool get _last => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final cb = widget.onFinish;
    if (cb != null) {
      cb();
      return;
    }
    final auth = context.read<AuthProvider>();
    await OnboardingStore.markDone();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.landingFor(auth));
  }

  void _next() {
    if (_last) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: TextButton(
                    key: const Key('onb_skip'),
                    onPressed: _finish,
                    child: Text(
                      'تخطي',
                      style: TextStyle(
                        color: _last ? Colors.transparent : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => _PageView(page: _pages[i]),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? AppColors.teal : AppColors.border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                child: ElevatedButton(
                  key: const Key('onb_next'),
                  onPressed: _next,
                  child: Text(
                    _last ? 'ابدأ الآن' : 'التالي',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _PageView extends StatelessWidget {
  final _Page page;
  const _PageView({required this.page});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: page.accent.withAlpha(38),
                border: Border.all(color: page.accent.withAlpha(110), width: 2),
              ),
              child: Icon(page.icon, size: 74, color: page.accent),
            )
                .animate()
                .fadeIn(duration: 450.ms)
                .scale(begin: const Offset(.8, .8), duration: 450.ms),
            const SizedBox(height: 36),
            Text(
              page.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ).animate().fadeIn(delay: 150.ms).slideY(begin: .15),
            const SizedBox(height: 14),
            Text(
              page.body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                height: 1.7,
                color: AppColors.muted,
              ),
            ).animate().fadeIn(delay: 300.ms).slideY(begin: .15),
          ],
        ),
      );
}
