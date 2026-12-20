import 'package:cloud_firestore/cloud_firestore.dart';

/// One row of the inbox ("الرسائل").
class ChatSummary {
  final String id;
  final String listingId;
  final String listingTitle;
  final List<String> members;
  final Map<String, String> names;
  final String last;
  final DateTime? updatedAt;

  const ChatSummary({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.members,
    required this.names,
    required this.last,
    this.updatedAt,
  });

  factory ChatSummary.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    final rawNames = m['names'];
    final ts = m['updatedAt'];
    return ChatSummary(
      id: d.id,
      listingId: '${m['listingId'] ?? ''}',
      listingTitle: '${m['listingTitle'] ?? ''}',
      members: [for (final x in (m['members'] as List? ?? const [])) '$x'],
      names: rawNames is Map
          ? rawNames.map((k, v) => MapEntry('$k', '$v'))
          : const {},
      last: '${m['last'] ?? ''}',
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  String otherId(String me) =>
      members.firstWhere((m) => m != me, orElse: () => '');

  String otherName(String me) {
    final n = (names[otherId(me)] ?? '').trim();
    return n.isEmpty ? 'مستخدم' : n;
  }
}
