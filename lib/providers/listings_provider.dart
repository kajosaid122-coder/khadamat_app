import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/listing.dart';

class ListingsProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool saving = false;

  /// The photo is stored inside the listing document (Cloud Storage needs the
  /// paid plan), so it must stay small: the picker resizes it to ~640px.
  static const _maxImageBytes = 150 * 1024;

  /// Equality filters only, so no composite index is required.
  /// Newest first is applied on the device.
  Stream<List<Listing>> stream({String? category, String? type}) {
    Query<Map<String, dynamic>> q = _db.collection('listings');
    if (type != null) q = q.where('type', isEqualTo: type);
    if (category != null) q = q.where('category', isEqualTo: category);
    return q.limit(40).snapshots().map((s) {
      final list = s.docs.map(Listing.fromDoc).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(2000))
          .compareTo(a.createdAt ?? DateTime(2000)));
      return list;
    });
  }

  Future<void> add({
    required String title,
    required String category,
    required String type,
    required String description,
    required double price,
    required String unit,
    required File image,
  }) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw StateError('not signed in');
    final bytes = await image.readAsBytes();
    if (bytes.length > _maxImageBytes) {
      throw StateError('image too large');
    }
    saving = true;
    notifyListeners();
    try {
      await _db.collection('listings').add({
        'ownerId': u.uid,
        'ownerName': u.displayName ?? '',
        'title': title,
        'category': category,
        'type': type,
        'description': description,
        'price': price,
        'unit': unit,
        'imageB64': base64Encode(bytes),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
