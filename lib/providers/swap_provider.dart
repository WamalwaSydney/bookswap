import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/swap_model.dart';
import '../models/user_model.dart';
import 'book_provider.dart';
import 'chat_provider.dart';

class SwapProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String swapsCollection = 'swaps';

  UserModel? _currentUser;
  List<SwapOffer> _myOffers = [];
  List<SwapOffer> _receivedOffers = [];
  List<SwapOffer> _offers = []; // Combined list for all offers

  List<SwapOffer> get myOffers => _myOffers;
  List<SwapOffer> get receivedOffers => _receivedOffers;
  List<SwapOffer> get offers => _offers;

  /// Called when the authenticated user changes
  void updateUser(UserModel? user) {
    _currentUser = user;
    if (user != null) {
      _listenToMyOffers();
      _listenToReceivedOffers();
      _listenToAllOffers();
    } else {
      _myOffers = [];
      _receivedOffers = [];
      _offers = [];
      notifyListeners();
    }
  }

  /// Listen to offers made by the current user
  void _listenToMyOffers() {
    if (_currentUser == null) return;

    _firestore
        .collection(swapsCollection)
        .where('requesterId', isEqualTo: _currentUser!.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _myOffers = snapshot.docs
          .map((doc) => SwapOffer.fromMap(doc.data(), doc.id))
          .toList();
      notifyListeners();
    });
  }

  /// Listen to offers received by the current user
  void _listenToReceivedOffers() {
    if (_currentUser == null) return;

    _firestore
        .collection(swapsCollection)
        .where('ownerId', isEqualTo: _currentUser!.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _receivedOffers = snapshot.docs
          .map((doc) => SwapOffer.fromMap(doc.data(), doc.id))
          .toList();
      notifyListeners();
    });
  }

  /// Listen to all offers involving the current user
  void _listenToAllOffers() {
    if (_currentUser == null) return;

    _firestore
        .collection(swapsCollection)
        .where('participants', arrayContains: _currentUser!.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _offers = snapshot.docs
          .map((doc) => SwapOffer.fromMap(doc.data(), doc.id))
          .toList();
      notifyListeners();
    });
  }

  /// Create a new swap offer
  Future<String?> createSwapOffer({
    required String requestedBookId,
    required String offeredBookId,
    required BookProvider bookProvider,
    required ChatProvider chatProvider,
  }) async {
    if (_currentUser == null) return 'User not authenticated';

    try {
      final requestedBook = bookProvider.getBookById(requestedBookId);
      final offeredBook = bookProvider.getBookById(offeredBookId);

      if (requestedBook == null || offeredBook == null) {
        return 'One or both books not found.';
      }

      if (requestedBook.ownerId == _currentUser!.uid) {
        return 'Cannot swap for your own book.';
      }

      if (!requestedBook.isAvailable) {
        return 'The requested book is no longer available.';
      }

      if (!offeredBook.isAvailable) {
        return 'Your offered book is no longer available.';
      }

      // 1️⃣ Create chat for the swap
      final chatId = await chatProvider.createChat(
        participant1Id: _currentUser!.uid,
        participant1Name: _currentUser!.name,
        participant2Id: requestedBook.ownerId,
        participant2Name: requestedBook.ownerName,
      );

      // 2️⃣ Create the swap offer object
      final newSwap = SwapOffer(
        id: '',
        requestedBookId: requestedBookId,
        offeredBookId: offeredBookId,
        requesterId: _currentUser!.uid,
        requesterName: _currentUser!.name,
        ownerId: requestedBook.ownerId,
        ownerName: requestedBook.ownerName,
        status: SwapStatus.pending,
        createdAt: DateTime.now(),
        chatId: chatId,
      );

      // 3️⃣ Store in Firestore
      final docRef = await _firestore.collection(swapsCollection).add(newSwap.toMap());

      // 4️⃣ Mark both books unavailable while the swap is pending
      await bookProvider.updateBook(requestedBook.copyWith(
        isAvailable: false,
        swapOfferId: docRef.id,
      ));
      await bookProvider.updateBook(offeredBook.copyWith(
        isAvailable: false,
        swapOfferId: docRef.id,
      ));

      return null; // success
    } catch (e) {
      return e.toString();
    }
  }

  /// Update the status (pending → accepted / rejected)
  Future<String?> updateSwapStatus(String swapId, SwapStatus newStatus) async {
    if (_currentUser == null) return 'User not authenticated';

    try {
      final swapDoc = await _firestore.collection(swapsCollection).doc(swapId).get();
      if (!swapDoc.exists) return 'Swap offer not found.';

      final swap = SwapOffer.fromMap(swapDoc.data()!, swapDoc.id);

      if (swap.ownerId != _currentUser!.uid) {
        return 'You are not authorized to update this swap.';
      }

      // ✅ Use the new public static conversion helper
      await _firestore.collection(swapsCollection).doc(swapId).update({
        'status': SwapOffer.statusToString(newStatus),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Handle book availability based on swap status
      await _handleBookAvailability(swap, newStatus);

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Handle book availability when swap status changes
  Future<void> _handleBookAvailability(SwapOffer swap, SwapStatus newStatus) async {
    // This would typically interact with BookProvider
    // For now, we'll just log the action
    debugPrint('🔄 Handling book availability for swap ${swap.id}');
    debugPrint('   New status: ${SwapOffer.statusToString(newStatus)}');

    if (newStatus == SwapStatus.rejected) {
      debugPrint('   Books should be made available again');
      // Implement logic to make books available again
    } else if (newStatus == SwapStatus.accepted) {
      debugPrint('   Swap completed - books remain unavailable');
      // Books remain swapped/unavailable
    }
  }

  /// Get completed offers sent by the current user
  List<SwapOffer> getCompletedOffersSentByMe() {
    final currentUserId = _currentUser?.uid;
    if (currentUserId == null) return [];

    return _offers.where((offer) =>
    offer.requesterId == currentUserId &&
        offer.status == SwapStatus.accepted
    ).toList();
  }

  /// Get completed offers received by the current user
  List<SwapOffer> getCompletedOffersReceivedByMe() {
    final currentUserId = _currentUser?.uid;
    if (currentUserId == null) return [];

    return _offers.where((offer) =>
    offer.ownerId == currentUserId &&
        offer.status == SwapStatus.accepted
    ).toList();
  }

  /// Get a specific swap offer by ID
  SwapOffer? getSwapById(String swapId) {
    try {
      return _offers.firstWhere((offer) => offer.id == swapId);
    } catch (e) {
      return null;
    }
  }

  /// Get pending offers sent by the current user
  List<SwapOffer> getPendingOffersSentByMe() {
    final currentUserId = _currentUser?.uid;
    if (currentUserId == null) return [];

    return _offers.where((offer) =>
    offer.requesterId == currentUserId &&
        offer.status == SwapStatus.pending
    ).toList();
  }

  /// Get pending offers received by the current user
  List<SwapOffer> getPendingOffersReceivedByMe() {
    final currentUserId = _currentUser?.uid;
    if (currentUserId == null) return [];

    return _offers.where((offer) =>
    offer.ownerId == currentUserId &&
        offer.status == SwapStatus.pending
    ).toList();
  }

  /// Get rejected offers (both sent and received)
  List<SwapOffer> getRejectedOffers() {
    final currentUserId = _currentUser?.uid;
    if (currentUserId == null) return [];

    return _offers.where((offer) =>
    (offer.requesterId == currentUserId || offer.ownerId == currentUserId) &&
        offer.status == SwapStatus.rejected
    ).toList();
  }

  /// Cancel a swap offer (only if it's still pending and user is the requester)
  Future<String?> cancelSwapOffer(String swapId) async {
    if (_currentUser == null) return 'User not authenticated';

    try {
      final swapDoc = await _firestore.collection(swapsCollection).doc(swapId).get();
      if (!swapDoc.exists) return 'Swap offer not found.';

      final swap = SwapOffer.fromMap(swapDoc.data()!, swapDoc.id);

      if (swap.requesterId != _currentUser!.uid) {
        return 'You can only cancel offers you created.';
      }

      if (swap.status != SwapStatus.pending) {
        return 'You can only cancel pending offers.';
      }

      await _firestore.collection(swapsCollection).doc(swapId).delete();

      // Make books available again
      // This would typically call BookProvider methods
      debugPrint('📚 Books should be made available again after cancelation');

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Get swap statistics for the current user
  Map<String, int> getSwapStatistics() {
    final currentUserId = _currentUser?.uid;
    if (currentUserId == null) return {};

    final sentOffers = _offers.where((offer) => offer.requesterId == currentUserId);
    final receivedOffers = _offers.where((offer) => offer.ownerId == currentUserId);

    return {
      'totalSent': sentOffers.length,
      'totalReceived': receivedOffers.length,
      'pendingSent': sentOffers.where((o) => o.status == SwapStatus.pending).length,
      'pendingReceived': receivedOffers.where((o) => o.status == SwapStatus.pending).length,
      'acceptedSent': sentOffers.where((o) => o.status == SwapStatus.accepted).length,
      'acceptedReceived': receivedOffers.where((o) => o.status == SwapStatus.accepted).length,
      'rejectedSent': sentOffers.where((o) => o.status == SwapStatus.rejected).length,
      'rejectedReceived': receivedOffers.where((o) => o.status == SwapStatus.rejected).length,
    };
  }

  /// Refresh all swap data
  Future<void> refreshSwaps() async {
    if (_currentUser == null) return;

    // The listeners will automatically update the data
    // This method can be called to force a refresh if needed
    notifyListeners();
  }

  /// Check if user has any active swaps for a specific book
  bool hasActiveSwapForBook(String bookId) {
    return _offers.any((offer) =>
    (offer.requestedBookId == bookId || offer.offeredBookId == bookId) &&
        offer.status == SwapStatus.pending
    );
  }

  /// Get all swaps involving a specific book
  List<SwapOffer> getSwapsForBook(String bookId) {
    return _offers.where((offer) =>
    offer.requestedBookId == bookId || offer.offeredBookId == bookId
    ).toList();
  }
}