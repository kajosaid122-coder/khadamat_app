import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/chat_summary.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../chat/chat_screen.dart';

/// "الرسائل": every conversation I'm part of, as renter OR as owner.
class InboxTab extends StatelessWidget {
  const InboxTab({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().uid;
    return StreamBuilder<List<ChatSummary>>(
      stream: context.read<ChatProvider>().inbox(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
              icon: Icons.cloud_off, text: 'تعذر تحميل الرسائل');
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final chats = snap.data!;
        if (chats.isEmpty) {
          return const EmptyState(
            icon: Icons.chat_bubble_outline,
            text: 'مفيش رسائل لسه.\nافتح إعلان وابدأ المحادثة.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: chats.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final c = chats[i];
            return Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              child: ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.card,
                  child: Icon(Icons.person_outline),
                ),
                title: Text(c.otherName(me),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${c.listingTitle}\n${c.last}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted),
                ),
                isThreeLine: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      args: ChatArgs(
                        chatId: c.id,
                        listingId: c.listingId,
                        listingTitle: c.listingTitle,
                        peerId: c.otherId(me),
                        peerName: c.otherName(me),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
