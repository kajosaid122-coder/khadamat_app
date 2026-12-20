import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/deal.dart';
import '../../models/payment_models.dart';
import '../../providers/payments_provider.dart';

Future<void> showPaySheet(BuildContext context, Deal deal, double amount) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => PaySheet(deal: deal, amount: amount),
    );

enum _Step { choose, manual }

class PaySheet extends StatefulWidget {
  final Deal deal;
  final double amount;

  const PaySheet({super.key, required this.deal, required this.amount});

  @override
  State<PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<PaySheet> {
  _Step _step = _Step.choose;
  PaymentInfo? _info;
  String _method = 'instapay';
  final _ref = TextEditingController();
  File? _receipt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ref.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final info = await context.read<PaymentsProvider>().loadInfo();
    if (mounted) setState(() => _info = info);
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showMsg(context, 'تم النسخ');
  }

  Future<void> _pickReceipt() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1000,
      imageQuality: 60,
    );
    if (x != null && mounted) setState(() => _receipt = File(x.path));
  }

  void _startManual(String method) => setState(() {
        _method = method;
        _step = _Step.manual;
      });

  Future<void> _submitManual() async {
    final ref = Validators.normalizeDigits(_ref.text.trim());
    if (ref.length < 6) {
      showMsg(context, 'اكتب رقم العملية أو المرجع بشكل صحيح');
      return;
    }
    final receipt = _receipt;
    if (receipt == null) {
      showMsg(context, 'ارفع صورة إيصال التحويل');
      return;
    }

    final p = context.read<PaymentsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    try {
      await p.submitTransferReference(
        dealId: widget.deal.id,
        method: _method,
        reference: ref,
        receipt: receipt,
      );
      if (!mounted) return;
      nav.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
              'تم إرسال رقم التحويل. لن يتم فتح التواصل إلا بعد موافقة الإدارة'),
        ),
      );
    } catch (e) {
      if (mounted) showMsg(context, PaymentsProvider.errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<PaymentsProvider>().busy;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 18, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (_step != _Step.choose)
                  IconButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => _step = _Step.choose),
                    icon: const Icon(Icons.arrow_forward),
                  ),
                Expanded(
                  child: Text(
                    'ادفع عمولتك: ${Money.egp(widget.amount)}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_info == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              _content(_info!, busy),
          ],
        ),
      ),
    );
  }

  Widget _content(PaymentInfo info, bool busy) {
    switch (_step) {
      case _Step.choose:
        return _choose(info);
      case _Step.manual:
        return _manual(info, busy);
    }
  }

  Widget _choose(PaymentInfo info) {
    if (!info.hasInstapay && !info.hasWallet) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'بيانات التحويل غير مضبوطة حاليًا. راجع الإدارة.',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    return Column(
      children: [
        if (info.hasInstapay)
          _option(
            icon: Icons.account_balance_outlined,
            title: 'إنستا باي',
            sub:
                'حوّل المبلغ وأرسل رقم العملية. يتم فتح التواصل بعد موافقة الإدارة.',
            onTap: () => _startManual('instapay'),
          ),
        if (info.hasWallet)
          _option(
            icon: Icons.phone_android,
            title: 'فودافون كاش / محفظة',
            sub:
                'حوّل المبلغ وأرسل رقم العملية. يتم فتح التواصل بعد موافقة الإدارة.',
            onTap: () => _startManual('wallet'),
          ),
      ],
    );
  }

  Widget _option({
    required IconData icon,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) =>
      Card(
        color: AppColors.card,
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: AppColors.teal),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_left),
        ),
      );

  Widget _manual(PaymentInfo info, bool busy) {
    final isInsta = _method == 'instapay';
    final target = isInsta ? info.instapayAddress : info.walletNumber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '١) حوّل ${Money.egp(widget.amount)} بالظبط ${isInsta ? 'على عنوان إنستا باي' : 'على رقم المحفظة'}:',
          style: const TextStyle(height: 1.5),
        ),
        const SizedBox(height: 8),
        _CopyRow(value: target, onCopy: () => _copy(target)),
        if (!isInsta && info.walletName.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'الاسم: ${info.walletName}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        const SizedBox(height: 14),
        const Text('٢) اكتب رقم العملية بعد التحويل:'),
        const SizedBox(height: 8),
        TextField(
          controller: _ref,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: 'رقم العملية / المرجع'),
        ),
        const SizedBox(height: 10),
        const Text('٣) ارفع صورة إيصال التحويل:'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy ? null : _pickReceipt,
          icon: Icon(_receipt == null
              ? Icons.add_photo_alternate_outlined
              : Icons.check_circle_outline),
          label: Text(_receipt == null ? 'اختيار صورة الإيصال' : 'تم اختيار الصورة'),
        ),
        const SizedBox(height: 16),
        BusyButton(
          label: 'إرسال رقم التحويل للمراجعة',
          busy: busy,
          onPressed: _submitManual,
        ),
      ],
    );
  }
}

class _CopyRow extends StatelessWidget {
  final String value;
  final VoidCallback onCopy;
  const _CopyRow({required this.value, required this.onCopy});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  value,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            IconButton(
              tooltip: 'نسخ',
              icon: const Icon(Icons.copy),
              onPressed: onCopy,
            ),
          ],
        ),
      );
}
