import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

const craftCategories = [
  'تكييف',
  'سباكة',
  'كهرباء',
  'نجارة',
  'بلاط وسيراميك',
  'أدوات صحية',
  'معدات',
  'أخرى',
];

const listingTypes = ['craftsman', 'equipment'];
const listingUnits = ['يوم', 'ساعة', 'مشوار'];

class Listing {
  final String id;
  final String ownerId;
  final String ownerName;
  final String title;
  final String category;
  final String type;
  final Uint8List? image;
  final String description;
  final String unit;
  final double price;
  final DateTime? createdAt;

  const Listing({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.title,
    required this.category,
    required this.type,
    this.image,
    required this.description,
    required this.price,
    required this.unit,
    this.createdAt,
  });

  factory Listing.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    final rawPrice = m['price'];
    final ts = m['createdAt'];
    return Listing(
      id: d.id,
      ownerId: '${m['ownerId'] ?? ''}',
      ownerName: '${m['ownerName'] ?? ''}',
      title: '${m['title'] ?? ''}',
      category: '${m['category'] ?? ''}',
      type: '${m['type'] ?? 'equipment'}',
      image: _decode(m['imageB64']),
      description: '${m['description'] ?? ''}',
      price: rawPrice is num ? rawPrice.toDouble() : 0.0,
      unit: '${m['unit'] ?? 'يوم'}',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  static Uint8List? _decode(Object? v) {
    if (v is! String || v.isEmpty) return null;
    try {
      return base64Decode(v);
    } catch (_) {
      return null;
    }
  }
}
