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

  List<SwapOffer> get myOffers => _myOffers;
  List<SwapOffer> get receivedOffers => _receivedOffers;

  /// Called when the authenticated user changes
  void updateUser(UserModel? user) {
    _currentUser = user;
    if (user != null) {
      _listenToMyOffers();
      _listenToReceivedOffers();
    } else {
      _myOffers = [];
      _receivedOffers = [];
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
      });

      // 🔁 Optional: logic to make books available again on rejection
      if (newStatus == SwapStatus.rejected) {
        // Ideally handled by BookProvider or a cloud function
      }

      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
