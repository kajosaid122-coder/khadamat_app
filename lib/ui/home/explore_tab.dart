import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/listing.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/listings_provider.dart';
import '../chat/chat_screen.dart';

class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  String _type = 'craftsman';
  String? _cat;

  void _open(Listing l) {
    final me = context.read<AuthProvider>().uid;
    if (me.isEmpty) return;
    if (me == l.ownerId) {
      showMsg(context, 'ده إعلانك إنت');
      return;
    }
    final chatId = context.read<ChatProvider>().chatId(me, l.ownerId, l.id);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          args: ChatArgs(
            chatId: chatId,
            listingId: l.id,
            listingTitle: l.title,
            peerId: l.ownerId,
            peerName: l.ownerName,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = auth.displayName.isEmpty ? 'بك' : auth.displayName;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('أهلاً $name 👋',
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w800)),
                          const Text('محتاج إيه النهارده؟',
                              style: TextStyle(color: AppColors.muted)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'تسجيل الخروج',
                      onPressed: auth.logout,
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(children: [
                    _seg('صنايعية', 'craftsman'),
                    _seg('معدات للإيجار', 'equipment'),
                  ]),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _chip('الكل', null),
                      for (final c in craftCategories) _chip(c, c),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        StreamBuilder<List<Listing>>(
          stream: context
              .read<ListingsProvider>()
              .stream(type: _type, category: _cat),
          builder: (context, snap) {
            if (snap.hasError) {
              return const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                    icon: Icons.cloud_off, text: 'تعذر تحميل البيانات'),
              );
            }
            if (!snap.hasData) {
              return const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final items = snap.data!;
            if (items.isEmpty) {
              return const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.inbox_outlined,
                  text: 'لا يوجد عناصر بعد، كن أول من يضيف!',
                ),
              );
            }
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: .78,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) => _card(items[i]),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _seg(String t, String v) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _type = v),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              gradient: _type == v ? AppColors.gradient : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child:
                  Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      );

  Widget _chip(String t, String? v) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(t),
          selected: _cat == v,
          selectedColor: AppColors.teal,
          onSelected: (_) => setState(() => _cat = v),
        ),
      );

  Widget _card(Listing l) => GestureDetector(
        onTap: () => _open(l),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: l.image == null
                    ? const Center(child: Icon(Icons.image_not_supported))
                    : Image.memory(
                        l.image!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.image_not_supported)),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('${Money.egp(l.price)} / ${l.unit}',
                        style: const TextStyle(color: AppColors.orange)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
