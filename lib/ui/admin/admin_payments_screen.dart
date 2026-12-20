import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/payment_models.dart';
import '../../providers/payments_provider.dart';

class AdminPaymentsBody extends StatefulWidget {
  const AdminPaymentsBody({super.key});

  @override
  State<AdminPaymentsBody> createState() => _AdminPaymentsBodyState();
}

class _AdminPaymentsBodyState extends State<AdminPaymentsBody> {
  late final Stream<List<PaymentItem>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<PaymentsProvider>().reviewQueue();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<PaymentItem>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const EmptyState(
                icon: Icons.lock_outline, text: 'مش مسموح لك تشوف الصفحة دي');
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const EmptyState(
                icon: Icons.task_alt, text: 'مفيش تحويلات بتستنى مراجعة');
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (_, i) => _PaymentCard(item: items[i]),
          );
        },
      );
}

class _PaymentCard extends StatefulWidget {
  final PaymentItem item;
  const _PaymentCard({required this.item});

  @override
  State<_PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends State<_PaymentCard> {
  String get _methodLabel => switch (widget.item.method) {
        'instapay' => 'إنستا باي',
        'wallet' => 'محفظة',
        'fawry' => 'فوري',
        _ => widget.item.method,
      };

  Future<void> _decide(bool approve) async {
    final p = context.read<PaymentsProvider>();
    var reason = '';
    if (!approve) {
      final r = await _askReason();
      if (r == null) return;
      reason = r;
    }
    try {
      await p.review(
        paymentId: widget.item.id,
        approve: approve,
        reason: reason,
      );
      if (mounted) {
        showMsg(
          context,
          approve
              ? 'تمت الموافقة وفتح التواصل بين الطرفين'
              : 'تم الرفض وإبقاء الاتفاق مغلقًا',
        );
      }
    } catch (e) {
      if (mounted) showMsg(context, PaymentsProvider.errorText(e));
    }
  }

  Future<void> _showReceipt() async {
    final p = context.read<PaymentsProvider>();
    try {
      final bytes = await p.receiptBytes(widget.item.id);
      if (!mounted) return;
      if (bytes == null) {
        showMsg(context, 'مفيش صورة إيصال للطلب ده');
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: InteractiveViewer(child: Image.memory(bytes)),
        ),
      );
    } catch (e) {
      if (mounted) showMsg(context, PaymentsProvider.errorText(e));
    }
  }

  Future<String?> _askReason() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('سبب الرفض'),
        content: TextField(
          controller: c,
          decoration:
              const InputDecoration(labelText: 'مثلاً: التحويل لم يصل بعد'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('رفض')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final busy = context.watch<PaymentsProvider>().busy;
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              it.amount > 0
                  ? '${Money.egp(it.amount)} • $_methodLabel'
                  : 'تحويل $_methodLabel',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              it.role == 'buyer' ? 'عمولة الطرف الطالب' : 'عمولة صاحب الخدمة',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            if (it.userEmail.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'المستخدم: ${it.userEmail}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
            if (it.dealId.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'رقم الاتفاق: ${it.dealId}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
            if (it.reference.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: SelectableText('رقم العملية: ${it.reference}'),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: it.reference));
                      showMsg(context, 'تم نسخ رقم العملية');
                    },
                  ),
                ],
              ),
            ],
            if (it.note.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'ملحوظة: ${it.note}',
                style: const TextStyle(color: AppColors.orange),
              ),
            ],
            if (it.isManual)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _showReceipt,
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('عرض صورة الإيصال'),
                ),
              ),
            const SizedBox(height: 12),
            if (it.canReview)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: busy ? null : () => _decide(true),
                      child: const Text('موافقة وفتح التواصل'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => _decide(false),
                      child: const Text('رفض'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
