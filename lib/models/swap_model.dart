import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the possible states of a swap offer.
enum SwapStatus { pending, accepted, rejected }

/// Represents a swap offer between two users.
class SwapOffer {
  final String id;
  final String requestedBookId;
  final String offeredBookId;
  final String requesterId;
  final String requesterName;
  final String ownerId;
  final String ownerName;
  final SwapStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt; // Add this field
  final String? chatId;

  SwapOffer({
    required this.id,
    required this.requestedBookId,
    required this.offeredBookId,
    required this.requesterId,
    required this.requesterName,
    required this.ownerId,
    required this.ownerName,
    required this.status,
    required this.createdAt,
    this.updatedAt, // Add this
    this.chatId,
  });

  /// Create an object from Firestore data
  factory SwapOffer.fromMap(Map<String, dynamic> map, String id) {
    DateTime createdAt;
    DateTime? updatedAt;

    final createdAtValue = map['createdAt'];
    if (createdAtValue is Timestamp) {
      createdAt = createdAtValue.toDate();
    } else if (createdAtValue is String) {
      createdAt = DateTime.tryParse(createdAtValue) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    // Handle updatedAt
    final updatedAtValue = map['updatedAt'];
    if (updatedAtValue is Timestamp) {
      updatedAt = updatedAtValue.toDate();
    } else if (updatedAtValue is String) {
      updatedAt = DateTime.tryParse(updatedAtValue);
    }

    return SwapOffer(
      id: id,
      requestedBookId: map['requestedBookId'] ?? '',
      offeredBookId: map['offeredBookId'] ?? '',
      requesterId: map['requesterId'] ?? '',
      requesterName: map['requesterName'] ?? '',
      ownerId: map['ownerId'] ?? '',
      ownerName: map['ownerName'] ?? '',
      status: statusFromString(map['status'] ?? 'pending'),
      createdAt: createdAt,
      updatedAt: updatedAt, // Add this
      chatId: map['chatId'] as String?,
    );
  }

  /// Convert the object to a map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'requestedBookId': requestedBookId,
      'offeredBookId': offeredBookId,
      'requesterId': requesterId,
      'requesterName': requesterName,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'status': statusToString(status),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null, // Add this
      'chatId': chatId,
    };
  }

  /// Public static helpers for converting enum <-> string
  static String statusToString(SwapStatus status) {
    switch (status) {
      case SwapStatus.pending:
        return 'Pending';
      case SwapStatus.accepted:
        return 'Accepted';
      case SwapStatus.rejected:
        return 'Rejected';
    }
  }

  static SwapStatus statusFromString(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return SwapStatus.accepted;
      case 'rejected':
        return SwapStatus.rejected;
      case 'pending':
      default:
        return SwapStatus.pending;
    }
  }

  /// Convenience getter
  String get statusString => statusToString(status);

  /// Copy with updated fields
  SwapOffer copyWith({
    String? id,
    String? requestedBookId,
    String? offeredBookId,
    String? requesterId,
    String? requesterName,
    String? ownerId,
    String? ownerName,
    SwapStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt, // Add this
    String? chatId,
  }) {
    return SwapOffer(
      id: id ?? this.id,
      requestedBookId: requestedBookId ?? this.requestedBookId,
      offeredBookId: offeredBookId ?? this.offeredBookId,
      requesterId: requesterId ?? this.requesterId,
      requesterName: requesterName ?? this.requesterName,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt, // Add this
      chatId: chatId ?? this.chatId,
    );
  }

}

