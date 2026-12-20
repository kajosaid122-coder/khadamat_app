import 'package:cloud_firestore/cloud_firestore.dart';

/// Lifecycle of a deal:
/// proposed -> accepted -> unlocked   (or declined)
///
/// Money fields are stored in piasters (priceCents / *FeeCents); the rules in
/// firestore.rules re-compute the fee, so the app cannot lower it.
enum DealStatus { proposed, accepted, unlocked, declined }

DealStatus _statusFrom(Object? v) => switch ('$v') {
      'accepted' => DealStatus.accepted,
      'unlocked' => DealStatus.unlocked,
      'declined' => DealStatus.declined,
      _ => DealStatus.proposed,
    };

class Deal {
  final String id;
  final String chatId;
  final String listingId;
  final String listingTitle;
  final String buyerId;
  final String sellerId;
  final String buyerName;
  final String sellerName;
  final String proposedBy;
  final double price;
  final double buyerFee;
  final double sellerFee;
  final bool buyerFeePaid;
  final bool sellerFeePaid;
  final bool buyerPending;
  final bool sellerPending;
  final DealStatus status;
  final Map<String, String> contacts;
  final DateTime? createdAt;

  const Deal({
    required this.id,
    required this.chatId,
    required this.listingId,
    required this.listingTitle,
    required this.buyerId,
    required this.sellerId,
    required this.buyerName,
    required this.sellerName,
    required this.proposedBy,
    required this.price,
    required this.buyerFee,
    required this.sellerFee,
    required this.buyerFeePaid,
    required this.sellerFeePaid,
    this.buyerPending = false,
    this.sellerPending = false,
    required this.status,
    required this.contacts,
    this.createdAt,
  });

  factory Deal.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    double egp(Object? cents) => cents is num ? cents / 100 : 0.0;
    final rawContacts = m['contacts'];
    final ts = m['createdAt'];
    return Deal(
      id: d.id,
      chatId: '${m['chatId'] ?? ''}',
      listingId: '${m['listingId'] ?? ''}',
      listingTitle: '${m['listingTitle'] ?? ''}',
      buyerId: '${m['buyerId'] ?? ''}',
      sellerId: '${m['sellerId'] ?? ''}',
      buyerName: '${m['buyerName'] ?? ''}',
      sellerName: '${m['sellerName'] ?? ''}',
      proposedBy: '${m['proposedBy'] ?? ''}',
      price: egp(m['priceCents']),
      buyerFee: egp(m['buyerFeeCents']),
      sellerFee: egp(m['sellerFeeCents']),
      buyerFeePaid: m['buyerFeePaid'] == true,
      sellerFeePaid: m['sellerFeePaid'] == true,
      buyerPending: m['buyerPending'] == true,
      sellerPending: m['sellerPending'] == true,
      status: _statusFrom(m['status']),
      contacts: rawContacts is Map
          ? rawContacts.map((k, v) => MapEntry('$k', '$v'))
          : const {},
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  bool isBuyer(String uid) => uid == buyerId;
  String otherId(String uid) => uid == buyerId ? sellerId : buyerId;
  String otherName(String uid) => uid == buyerId ? sellerName : buyerName;
  double feeOf(String uid) => uid == buyerId ? buyerFee : sellerFee;
  bool paidBy(String uid) => uid == buyerId ? buyerFeePaid : sellerFeePaid;

  /// A transfer receipt was sent and is waiting for review.
  bool pendingBy(String uid) => uid == buyerId ? buyerPending : sellerPending;
  String? contactOf(String uid) => contacts[uid];
}
