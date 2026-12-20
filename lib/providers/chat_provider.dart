import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/utils/contact_filter.dart';
import '../models/chat_summary.dart';

class ContactBlockedException implements Exception {
  const ContactBlockedException();
}

class ChatProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _me => FirebaseAuth.instance.currentUser?.uid ?? '';

  String chatId(String a, String b, String listingId) {
    final s = [a, b]..sort();
    return '${s[0]}_${s[1]}_$listingId';
  }

  Stream<List<ChatSummary>> inbox() {
    if (_me.isEmpty) return const Stream.empty();
    return _db
        .collection('chats')
        .where('members', arrayContains: _me)
        .limit(100)
        .snapshots()
        .map((s) {
      final list = s.docs.map(ChatSummary.fromDoc).toList();
      list.sort((a, b) => (b.updatedAt ?? DateTime(2000))
          .compareTo(a.updatedAt ?? DateTime(2000)));
      return list;
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messages(String chatId) => _db
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .orderBy('at')
      .limitToLast(100)
      .snapshots();

  Future<void> send({
    required String chatId,
    required String listingId,
    required String listingTitle,
    required String peerId,
    required String peerName,
    required String text,
  }) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw StateError('not signed in');
    final t = text.trim();
    if (t.isEmpty || t.length > AppConfig.maxMessageLength) return;
    if (ContactFilter.containsContact(t)) throw const ContactBlockedException();

    final chat = _db.collection('chats').doc(chatId);
    final msg = chat.collection('messages').doc();
    final batch = _db.batch();
    batch.set(
      chat,
      {
        'members': ([u.uid, peerId]..sort()),
        'listingId': listingId,
        'listingTitle': listingTitle,
        'names': {
          u.uid: u.displayName ?? '',
          peerId: peerName,
        },
        'last': t.length > 80 ? '${t.substring(0, 80)}…' : t,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(msg, {
      'from': u.uid,
      'text': t,
      'at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
