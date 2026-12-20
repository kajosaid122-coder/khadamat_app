import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/app_widgets.dart';
import '../../models/deal.dart';
import '../../providers/deals_provider.dart';
import 'deal_card.dart';

class DealsTab extends StatelessWidget {
  const DealsTab({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Deal>>(
        stream: context.read<DealsProvider>().mine(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const EmptyState(
                icon: Icons.cloud_off, text: 'تعذر تحميل الاتفاقات');
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final deals = snap.data!;
          if (deals.isEmpty) {
            return const EmptyState(
              icon: Icons.handshake_outlined,
              text: 'لسه مفيش اتفاقات.\nابدأ محادثة واتفق على السعر من جوه الشات.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 12, bottom: 24),
            itemCount: deals.length,
            itemBuilder: (_, i) => DealCard(deal: deals[i], showTitle: true),
          );
        },
      );
}
