import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/deal.dart';

class DealsProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const double commissionRate = 0.03;
  static const double maxPriceEgp = 1000000;

  bool busy = false;

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';

  Stream<List<Deal>> forChat(String chatId) {
    if (_me.isEmpty) return const Stream.empty();
    return _db
        .collection('deals')
        .where('participants', arrayContains: _me)
        .where('chatId', isEqualTo: chatId)
        .snapshots()
        .map(_toSortedList);
  }

  Stream<List<Deal>> mine() {
    if (_me.isEmpty) return const Stream.empty();
    return _db
        .collection('deals')
        .where('participants', arrayContains: _me)
        .limit(100)
        .snapshots()
        .map(_toSortedList);
  }

  List<Deal> _toSortedList(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs.map(Deal.fromDoc).toList();
    list.sort((a, b) => (b.createdAt ?? DateTime(2000))
        .compareTo(a.createdAt ?? DateTime(2000)));
    return list;
  }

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

  static int feeCentsFor(int priceCents) {
    final f = (priceCents * 3 + 50) ~/ 100;
    return f < 100 ? 100 : f;
  }

  Future<void> propose({
    required String chatId,
    required double price,
  }) {
    return _guard(() async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw StateError('سجّل الدخول أولًا');
      if (price <= 0 || price > maxPriceEgp) {
        throw ArgumentError('السعر غير صحيح');
      }

      final chatSnap = await _db.collection('chats').doc(chatId).get();
      final chat = chatSnap.data();
      if (!chatSnap.exists || chat == null) {
        throw StateError('ابدأ المحادثة الأول');
      }
      final members = List<String>.from(chat['members'] ?? const []);
      if (members.length != 2 || !members.contains(user.uid)) {
        throw StateError('مش طرف في المحادثة دي');
      }

      final listingId = (chat['listingId'] ?? '').toString();
      final listingSnap = await _db.collection('listings').doc(listingId).get();
      final listing = listingSnap.data();
      if (!listingSnap.exists || listing == null) {
        throw StateError('الإعلان لم يعد متاحًا');
      }
      final sellerId = (listing['ownerId'] ?? '').toString();
      if (!members.contains(sellerId)) {
        throw StateError('المحادثة غير صالحة');
      }
      final buyerId = members.firstWhere((m) => m != sellerId);

      final existing = await _db
          .collection('deals')
          .where('participants', arrayContains: user.uid)
          .where('chatId', isEqualTo: chatId)
          .get();
      final hasOpen = existing.docs.any((d) {
        final status = (d.data()['status'] ?? '').toString();
        return status == 'proposed' || status == 'accepted';
      });
      if (hasOpen) {
        throw StateError('فيه اتفاق شغال بالفعل');
      }

      final priceCents = (price * 100).round();
      final fee = feeCentsFor(priceCents);

      final namesMap = chat['names'] is Map
          ? Map<dynamic, dynamic>.from(chat['names'] as Map)
          : const <dynamic, dynamic>{};
      String name(String id) {
        final n = (namesMap[id] ?? '').toString().trim();
        return n.length > 60 ? n.substring(0, 60) : n;
      }

      final title = (listing['title'] ?? '').toString();

      await _db.collection('deals').add({
        'chatId': chatId,
        'listingId': listingId,
        'listingTitle': title.length > 80 ? title.substring(0, 80) : title,
        'sellerId': sellerId,
        'buyerId': buyerId,
        'sellerName': name(sellerId),
        'buyerName': name(buyerId),
        'participants': [sellerId, buyerId],
        'proposedBy': user.uid,
        'priceCents': priceCents,
        'rate': commissionRate,
        'sellerFeeCents': fee,
        'buyerFeeCents': fee,
        'sellerFeePaid': false,
        'buyerFeePaid': false,
        'sellerPending': false,
        'buyerPending': false,
        'status': 'proposed',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> respond({
    required String dealId,
    required bool accept,
  }) {
    return _guard(() async {
      if (FirebaseAuth.instance.currentUser == null) {
        throw StateError('سجّل الدخول أولًا');
      }
      await _db.collection('deals').doc(dealId).update({
        'status': accept ? 'accepted' : 'declined',
        'respondedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static String errorText(Object e) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return 'العملية دي مش مسموحة (ممكن الاتفاق اتغيرت حالته)';
      }
      final message = e.message;
      if (message != null && message.trim().isNotEmpty) return message;
    }
    if (e is ArgumentError && e.message != null) return e.message.toString();
    if (e is StateError && e.message.trim().isNotEmpty) return e.message;
    return 'حصل خطأ، حاول مرة تانية';
  }
}
