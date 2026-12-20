import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/deal.dart';
import '../../providers/auth_provider.dart';
import '../../providers/deals_provider.dart';
import 'pay_sheet.dart';
import 'phone_dialog.dart';

class DealCard extends StatelessWidget {
  final Deal deal;
  final bool showTitle;

  const DealCard({super.key, required this.deal, this.showTitle = false});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().uid;
    final busy = context.watch<DealsProvider>().busy;
    final other = deal.otherName(me).trim().isEmpty
        ? 'الطرف التاني'
        : deal.otherName(me).trim();

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showTitle) ...[
            Text(deal.listingTitle,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('مع $other',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              const Icon(Icons.handshake_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('الاتفاق: ${Money.egp(deal.price)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              _StatusChip(deal.status),
            ],
          ),
          const SizedBox(height: 10),
          ..._body(context, me, other, busy),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, String me, String other, bool busy) {
    switch (deal.status) {
      case DealStatus.proposed:
        if (deal.proposedBy == me) {
          return [_note('في انتظار رد $other على الاتفاق.')];
        }
        return [
          _note('$other اقترح الاتفاق ده. لو وافقت، يتم إرسال بيانات التحويل '
              'ومراجعة الإدارة (${Money.ratePercent()} • ${Money.egp(deal.feeOf(me))} عليك) '
              'قبل فتح بيانات التواصل.'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: busy ? null : () => _respond(context, true),
                  child: const Text('موافق'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : () => _respond(context, false),
                  child: const Text('رفض'),
                ),
              ),
            ],
          ),
        ];

      case DealStatus.accepted:
        final paid = deal.paidBy(me);
        final pending = deal.pendingBy(me);
        final otherPaid = deal.paidBy(deal.otherId(me));
        return [
          _feeRow('عمولتك (${Money.ratePercent()})', Money.egp(deal.feeOf(me)),
              paid),
          _feeRow('عمولة $other', Money.egp(deal.feeOf(deal.otherId(me))),
              otherPaid),
          const SizedBox(height: 10),
          if (pending)
            _note(
                'تم إرسال بيانات التحويل. بانتظار موافقة الإدارة لفتح التواصل.')
          else if (!paid)
            ElevatedButton.icon(
              onPressed: busy ? null : () => _pay(context),
              icon: const Icon(Icons.lock),
              label:
                  Text('إرسال بيانات التحويل (${Money.egp(deal.feeOf(me))})'),
            )
          else
            _note('بانتظار اعتماد الإدارة النهائي لفتح بيانات التواصل.'),
        ];

      case DealStatus.unlocked:
        final phone = deal.contactOf(deal.otherId(me));
        return [
          _note('تم اعتماد التحويل. بيانات التواصل مع $other:'),
          const SizedBox(height: 8),
          if (phone != null && phone.trim().isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(phone,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                  ),
                ),
                IconButton(
                  tooltip: 'نسخ',
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: phone));
                    if (context.mounted) showMsg(context, 'تم النسخ');
                  },
                ),
                IconButton.filled(
                  tooltip: 'اتصال',
                  icon: const Icon(Icons.call),
                  onPressed: () => _call(context, phone),
                ),
              ],
            )
          else
            _note('تم فتح الاتفاق، ولم يُسجّل رقم هاتف للطرف الآخر بعد.'),
        ];

      case DealStatus.declined:
        return [_note('تم رفض الاتفاق. لا يوجد تواصل مباشر مفتوح.')];
    }
  }

  Future<void> _respond(BuildContext context, bool accept) async {
    final provider = context.read<DealsProvider>();
    if (accept && !await ensurePhone(context)) {
      if (context.mounted) showMsg(context, 'لازم تسجل رقمك الأول');
      return;
    }
    try {
      await provider.respond(dealId: deal.id, accept: accept);
    } catch (e) {
      if (context.mounted) showMsg(context, DealsProvider.errorText(e));
    }
  }

  Future<void> _pay(BuildContext context) async {
    final me = context.read<AuthProvider>().uid;
    await showPaySheet(context, deal, deal.feeOf(me));
  }

  Future<void> _call(BuildContext context, String phone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!ok && context.mounted) showMsg(context, 'تعذر فتح الاتصال');
  }

  Widget _note(String t) =>
      Text(t, style: const TextStyle(color: AppColors.muted, height: 1.5));

  Widget _feeRow(String label, String value, bool paid) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Icon(paid ? Icons.check_circle : Icons.schedule,
                size: 18, color: paid ? AppColors.success : AppColors.orange),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _StatusChip extends StatelessWidget {
  final DealStatus status;
  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (status) {
      DealStatus.proposed => ('مقترح', AppColors.orange),
      DealStatus.accepted => ('بانتظار الموافقة', AppColors.blue),
      DealStatus.unlocked => ('معتمد', AppColors.success),
      DealStatus.declined => ('مرفوض', AppColors.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(46),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

String feeExplanation(double price) {
  final fee = Money.estimateFee(price);
  return 'عمولة ${Money.ratePercent()} على كل طرف: عليك ${Money.egp(fee)} '
      'وعلى الطرف التاني ${Money.egp(fee)}. '
      'لن يتم فتح بيانات التواصل إلا بعد تأكيد التحويل وموافقة الإدارة.';
}
