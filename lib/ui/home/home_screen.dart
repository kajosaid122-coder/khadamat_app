import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../admin/admin_payments_screen.dart';
import '../deals/deals_tab.dart';
import '../inbox/inbox_tab.dart';
import 'explore_tab.dart';

/// App shell: Explore / Messages / Deals.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // If the session ends (logout / disabled account), go back to login.
    final signedIn = context.select<AuthProvider, bool>((a) => a.signedIn);
    if (!signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.login, (route) => false);
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final isAdmin = context.select<AuthProvider, bool>((a) => a.isAdmin);
    // The review tab exists only for the admin account.
    final tabCount = isAdmin ? 4 : 3;
    final index = _index >= tabCount ? 0 : _index;

    return Scaffold(
      floatingActionButton: index == 0
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.orange,
              foregroundColor: Colors.black,
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.addListing),
              icon: const Icon(Icons.add),
              label: const Text('أضف خدمة/معدة'),
            )
          : null,
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: [
            const ExploreTab(),
            const InboxTab(),
            const DealsTab(),
            if (isAdmin) const AdminPaymentsBody(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.surface,
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.explore_outlined), label: 'الرئيسية'),
          const NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline), label: 'الرسائل'),
          const NavigationDestination(
              icon: Icon(Icons.handshake_outlined), label: 'اتفاقاتي'),
          if (isAdmin)
            const NavigationDestination(
                icon: Icon(Icons.fact_check_outlined), label: 'المراجعة'),
        ],
      ),
    );
  }
}
