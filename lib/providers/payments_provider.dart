import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/payment_models.dart';

class PaymentsProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const int maxReceiptBytes = 300 * 1024;

  bool busy = false;

  User? get _user => FirebaseAuth.instance.currentUser;
  String get _me => _user?.uid ?? '';

  Future<T> _guard<T>(Future<T> Function() body) async {
    busy = true;
    notifyListeners();
    try {
      return await body();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  static String? normalizeReference(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final rune in raw.runes) {
      final ch = String.fromCharCode(rune);
      final i = arabicDigits.indexOf(ch);
      b.write(i >= 0 ? '$i' : ch);
    }
    final s = b.toString().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (s.length < 6 || s.length > 40) return null;
    if (RegExp(r'^(.)\1+$').hasMatch(s)) return null;
    return s;
  }

  Future<PaymentInfo> loadInfo() async {
    try {
      final d = await _db.collection('appConfig').doc('payment').get();
      return PaymentInfo.fromMap(d.data());
    } catch (_) {
      return const PaymentInfo();
    }
  }

  Future<void> savePaymentConfig({
    required String instapayAddress,
    required String walletNumber,
    required String walletName,
  }) =>
      _guard(() async {
        await _db.collection('appConfig').doc('payment').set({
          'instapayAddress': instapayAddress.trim(),
          'walletNumber': walletNumber.trim(),
          'walletName': walletName.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

  Future<void> submitTransferReference({
    required String dealId,
    required String method,
    required String reference,
    required File receipt,
  }) =>
      _guard(() async {
        final user = _user;
        if (user == null) throw StateError('سجّل الدخول أولًا');

        final ref = normalizeReference(reference);
        if (ref == null) throw StateError('رقم العملية غير صحيح');

        final bytes = await receipt.readAsBytes();
        if (bytes.length > maxReceiptBytes) {
          throw StateError('الصورة كبيرة، اختار صورة أصغر');
        }

        final dealRef = _db.collection('deals').doc(dealId);
        final dealSnap = await dealRef.get();
        final d = dealSnap.data();
        if (!dealSnap.exists || d == null) {
          throw StateError('الاتفاق غير موجود');
        }
        if ('${d['status']}' != 'accepted') {
          throw StateError('الاتفاق لسه مش جاهز للدفع');
        }

        final isBuyer = user.uid == '${d['buyerId']}';
        final role = isBuyer ? 'buyer' : 'seller';
        if (d['${role}FeePaid'] == true || d['${role}Pending'] == true) {
          throw StateError('عمولتك اتدفعت أو بتتراجع بالفعل');
        }
        final amountCents = d['${role}FeeCents'];
        if (amountCents is! int) {
          throw StateError('بيانات الاتفاق غير مكتملة');
        }

        final payRef = _db.collection('payments').doc();
        final batch = _db.batch();
        batch.set(payRef, {
          'dealId': dealId,
          'role': role,
          'uid': user.uid,
          'userEmail': user.email ?? '',
          'method': method,
          'amountCents': amountCents,
          'reference': ref,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
        batch.set(_db.collection('transferRefs').doc(ref), {
          'paymentId': payRef.id,
          'uid': user.uid,
          'at': FieldValue.serverTimestamp(),
        });
        batch.set(_db.collection('paymentProofs').doc(payRef.id), {
          'uid': user.uid,
          'data': base64Encode(bytes),
          'at': FieldValue.serverTimestamp(),
        });
        batch.update(dealRef, {'${role}Pending': true});
        await batch.commit();
      });

  Stream<List<PaymentItem>> reviewQueue() {
    if (_me.isEmpty) return const Stream.empty();
    return _db
        .collection('payments')
        .where('status', whereIn: ['pending', 'needs_review'])
        .limit(100)
        .snapshots()
        .map((s) {
          final list = s.docs.map(PaymentItem.fromDoc).toList();
          list.sort((a, b) => (a.createdAt ?? DateTime(2000))
              .compareTo(b.createdAt ?? DateTime(2000)));
          return list;
        });
  }

  Future<Uint8List?> receiptBytes(String paymentId) async {
    final d = await _db.collection('paymentProofs').doc(paymentId).get();
    final data = d.data()?['data'];
    if (data is! String || data.isEmpty) return null;
    return base64Decode(data);
  }

  Future<void> review({
    required String paymentId,
    required bool approve,
    String reason = '',
  }) =>
      _guard(() async {
        final payRef = _db.collection('payments').doc(paymentId);

        await _db.runTransaction((tx) async {
          final paySnap = await tx.get(payRef);
          final p = paySnap.data();
          if (!paySnap.exists || p == null) {
            throw StateError('طلب الدفع غير موجود');
          }
          final status = '${p['status']}';
          if (status != 'pending' && status != 'needs_review') {
            throw StateError('الطلب ده اتراجع قبل كده');
          }

          final dealId = '${p['dealId']}';
          final role = '${p['role']}';
          final dealRef = _db.collection('deals').doc(dealId);
          final dealSnap = await tx.get(dealRef);
          final d = dealSnap.data();
          if (!dealSnap.exists || d == null) {
            throw StateError('الاتفاق غير موجود');
          }

          final commissionRef = _db.collection('commissions').doc(paymentId);
          final commissionSnap = await tx.get(commissionRef);

          final buyerPhone =
              await tx.get(_db.collection('userContacts').doc('${d['buyerId']}'));
          final sellerPhone =
              await tx.get(_db.collection('userContacts').doc('${d['sellerId']}'));

          if (!approve) {
            tx.update(payRef, {
              'status': 'rejected',
              'rejectReason': reason.trim(),
              'reviewedAt': FieldValue.serverTimestamp(),
              'reviewedBy': _me,
            });
            tx.update(dealRef, {'${role}Pending': false});
            tx.delete(_db.collection('transferRefs').doc('${p['reference']}'));
            return;
          }

          if (commissionSnap.exists) {
            throw StateError('العمولة دي اتسجلت قبل كده');
          }
          if ('${d['status']}' != 'accepted') {
            throw StateError('الاتفاق مش في حالة تسمح بالموافقة');
          }
          if (d['${role}FeePaid'] == true) {
            throw StateError('العمولة دي اتدفعت قبل كده');
          }
          final cents = p['amountCents'];
          if (cents is! int || cents != d['${role}FeeCents']) {
            throw StateError('المبلغ لا يطابق عمولة الاتفاق');
          }

          final otherRole = role == 'buyer' ? 'seller' : 'buyer';
          final bothPaid = d['${otherRole}FeePaid'] == true;

          final update = <String, dynamic>{
            '${role}FeePaid': true,
            '${role}Pending': false,
            '${role}PaidAt': FieldValue.serverTimestamp(),
          };
          if (bothPaid) {
            final bp = buyerPhone.data()?['phone'];
            final sp = sellerPhone.data()?['phone'];
            if (bp is String && sp is String) {
              update['status'] = 'unlocked';
              update['unlockedAt'] = FieldValue.serverTimestamp();
              update['contacts'] = {
                '${d['buyerId']}': bp,
                '${d['sellerId']}': sp,
              };
            }
          }

          tx.update(payRef, {
            'status': 'approved',
            'reviewedAt': FieldValue.serverTimestamp(),
            'reviewedBy': _me,
          });
          tx.update(dealRef, update);
          tx.set(commissionRef, {
            'dealId': dealId,
            'role': role,
            'method': '${p['method']}',
            'uid': '${p['uid']}',
            'amountCents': cents,
            'at': FieldValue.serverTimestamp(),
          });
          tx.set(
            _db.collection('stats').doc('revenue'),
            {
              'totalCents': FieldValue.increment(cents),
              'count': FieldValue.increment(1),
            },
            SetOptions(merge: true),
          );
        });
      });

  static String errorText(Object e) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return 'مش مسموح. ممكن رقم العملية ده اتستخدم قبل كده أو الاتفاق اتغيرت حالته';
      }
      final m = e.message;
      if (m != null && m.trim().isNotEmpty) return m;
    }
    if (e is StateError) {
      final message = e.message.toString();
      if (message.trim().isNotEmpty) return message;
    }
    return 'حصل خطأ، حاول مرة تانية';
  }
}
