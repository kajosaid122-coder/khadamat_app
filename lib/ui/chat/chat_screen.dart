import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/deal.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/deals_provider.dart';
import '../deals/deal_card.dart';
import '../deals/phone_dialog.dart';

/// Everything the chat needs to open, whether it comes from a listing card
/// or from the inbox.
class ChatArgs {
  final String chatId;
  final String listingId;
  final String listingTitle;
  final String peerId;
  final String peerName;

  const ChatArgs({
    required this.chatId,
    required this.listingId,
    required this.listingTitle,
    required this.peerId,
    required this.peerName,
  });
}

class ChatScreen extends StatefulWidget {
  final ChatArgs args;
  const ChatScreen({super.key, required this.args});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  late final String _me;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _messages;
  late final Stream<List<Deal>> _deals;
  bool _sending = false;

  ChatArgs get a => widget.args;
  String get _peerLabel => a.peerName.trim().isEmpty ? 'مستخدم' : a.peerName.trim();

  @override
  void initState() {
    super.initState();
    _me = context.read<AuthProvider>().uid;
    _messages = context.read<ChatProvider>().messages(a.chatId);
    _deals = context.read<DealsProvider>().forChat(a.chatId);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty || _me.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await context.read<ChatProvider>().send(
            chatId: a.chatId,
            listingId: a.listingId,
            listingTitle: a.listingTitle,
            peerId: a.peerId,
            peerName: a.peerName,
            text: t,
          );
      _ctrl.clear();
      _scrollToBottom();
    } on ContactBlockedException {
      if (mounted) {
        showMsg(context,
            'ممنوع إرسال أرقام أو روابط هنا. اتفقوا على السعر من زر "اتفاق" وهيظهرلكم رقم بعض بعد التأكيد.');
      }
    } catch (_) {
      if (mounted) {
        showMsg(context, 'تعذر إرسال الرسالة. تأكد من تأكيد بريدك والاتصال.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _proposeDeal() async {
    final provider = context.read<DealsProvider>();
    if (!await ensurePhone(context)) {
      if (mounted) showMsg(context, 'لازم تسجل رقمك الأول');
      return;
    }
    if (!mounted) return;
    final price = await _askPrice();
    if (price == null) return;
    try {
      await provider.propose(chatId: a.chatId, price: price);
    } catch (e) {
      if (mounted) showMsg(context, DealsProvider.errorText(e));
    }
  }

  Future<double?> _askPrice() {
    final ctrl = TextEditingController();
    final form = GlobalKey<FormState>();
    return showDialog<double>(
      context: context,
      builder: (ctx) {
        var preview = '';
        return StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('اتفاق على السعر'),
            content: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: ctrl,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'السعر المتفق عليه (جنيه)'),
                    onChanged: (v) {
                      final p = Validators.parsePrice(v);
                      setLocal(() => preview =
                          p == null ? '' : feeExplanation(p));
                    },
                    validator: (v) {
                      final p = Validators.parsePrice(v);
                      if (p == null) return 'اكتب سعر أكبر من صفر';
                      if (p > AppConfig.maxPrice) return 'السعر كبير جدًا';
                      return null;
                    },
                  ),
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(preview,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted, height: 1.5)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء')),
              TextButton(
                onPressed: () {
                  if (form.currentState!.validate()) {
                    Navigator.pop(ctx, Validators.parsePrice(ctrl.text));
                  }
                },
                child: const Text('إرسال الاقتراح'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_peerLabel, style: const TextStyle(fontSize: 16)),
            Text(a.listingTitle,
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
      ),
      body: Column(
        children: [
          _dealArea(),
          Expanded(child: _messageList()),
          _composer(),
        ],
      ),
    );
  }

  /// Latest deal card (or a hint + the "اتفاق" button when there is none).
  Widget _dealArea() => StreamBuilder<List<Deal>>(
        stream: _deals,
        builder: (context, snap) {
          final deals = snap.data ?? const <Deal>[];
          final latest = deals.isEmpty ? null : deals.first;
          final open = latest != null &&
              (latest.status == DealStatus.proposed ||
                  latest.status == DealStatus.accepted);
          return Column(
            children: [
              if (latest != null) DealCard(deal: latest),
              if (!open)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'اتفقوا على السعر من هنا. عمولة ${Money.ratePercent()} على كل طرف، وأرقام الموبايل بتظهر بعد التأكيد.',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.muted, height: 1.4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _proposeDeal,
                        icon: const Icon(Icons.handshake_outlined, size: 18),
                        label: const Text('اتفاق'),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      );

  Widget _messageList() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _messages,
        builder: (_, s) {
          if (s.hasError) {
            return const EmptyState(
                icon: Icons.cloud_off, text: 'تعذر تحميل الرسائل');
          }
          if (s.connectionState == ConnectionState.waiting && !s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = s.data?.docs ?? [];
          if (docs.isEmpty) {
            return const EmptyState(
                icon: Icons.chat_outlined, text: 'ابدأ المحادثة الآن');
          }
          _scrollToBottom();
          return ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final m = docs[i].data();
              final mine = m['from'] == _me;
              return Align(
                alignment: mine
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: Container(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * .75),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: mine ? AppColors.gradient : null,
                    color: mine ? null : AppColors.card,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text('${m['text'] ?? ''}'),
                ),
              );
            },
          );
        },
      );

  Widget _composer() => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  maxLength: AppConfig.maxMessageLength,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(
                    hintText: 'اكتب رسالة...',
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      );
}
