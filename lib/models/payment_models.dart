import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentInfo {
  final String instapayAddress;
  final String walletNumber;
  final String walletName;

  const PaymentInfo({
    this.instapayAddress = '',
    this.walletNumber = '',
    this.walletName = '',
  });

  factory PaymentInfo.fromMap(Map<String, dynamic>? m) {
    String s(Object? v) => v is String ? v.trim() : '';

    final d = m ?? const <String, dynamic>{};

    return PaymentInfo(
      instapayAddress: s(d['instapayAddress']),
      walletNumber: s(d['walletNumber']),
      walletName: s(d['walletName']),
    );
  }

  bool get hasInstapay => instapayAddress.isNotEmpty;
  bool get hasWallet => walletNumber.isNotEmpty;
  bool get anyMethod => hasInstapay || hasWallet;
}

class PaymentItem {
  final String id;
  final String dealId;
  final String uid;
  final String userEmail;
  final String role;
  final String method;
  final String status;
  final String reference;
  final String note;
  final String proofPath;
  final double amount;
  final DateTime? createdAt;

  const PaymentItem({
    required this.id,
    required this.dealId,
    required this.uid,
    required this.userEmail,
    required this.role,
    required this.method,
    required this.status,
    required this.reference,
    required this.note,
    this.proofPath = '',
    required this.amount,
    this.createdAt,
  });

  factory PaymentItem.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final m = doc.data() ?? const <String, dynamic>{};

    final cents = m['amountCents'];
    final amountNum = m['amount'];
    final ts = m['createdAt'];

    double resolvedAmount = 0;

    if (cents is num) {
      resolvedAmount = cents / 100;
    } else if (amountNum is num) {
      resolvedAmount = amountNum.toDouble();
    }

    return PaymentItem(
      id: doc.id,
      dealId: '${m['dealId'] ?? ''}',
      uid: '${m['uid'] ?? ''}',
      userEmail: '${m['userEmail'] ?? ''}',
      role: '${m['role'] ?? ''}',
      method: '${m['method'] ?? ''}',
      status: '${m['status'] ?? ''}',
      reference: '${m['reference'] ?? ''}',
      note: '${m['note'] ?? ''}',
      proofPath: '${m['proofPath'] ?? ''}',
      amount: resolvedAmount,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  bool get isManual => method == 'instapay' || method == 'wallet';

  bool get canReview =>
      isManual && (status == 'pending' || status == 'needs_review');
}
