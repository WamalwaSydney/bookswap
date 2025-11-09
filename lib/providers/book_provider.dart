import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/book_model.dart';
import '../models/user_model.dart';

class BookProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserModel? _currentUser;
  List<BookModel> _allBooks = [];
  List<BookModel> _myBooks = [];

  List<BookModel> get allBooks => _allBooks;
  List<BookModel> get myBooks => _myBooks;

  void updateUser(UserModel? user) {
    _currentUser = user;
    debugPrint('📚 BookProvider: User updated - ${user?.name ?? "null"}');

    if (user != null) {
      _listenToAllBooks();
      _listenToMyBooks();
    } else {
      _allBooks = [];
      _myBooks = [];
      notifyListeners();
    }
  }

  void _listenToAllBooks() {
    if (_currentUser == null) {
      debugPrint('❌ Cannot listen to all books: No current user');
      return;
    }

    debugPrint('👂 Listening to all books (excluding ${_currentUser!.uid})');

    // Simplified query without isNotEqualTo to avoid composite index requirement
    _firestore
        .collection('books')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      debugPrint('📦 Received ${snapshot.docs.length} total books from Firestore');

      // Filter out current user's books on client side
      _allBooks = snapshot.docs
          .map((doc) {
        try {
          return BookModel.fromMap(doc.data(), doc.id);
        } catch (e) {
          debugPrint('❌ Error parsing book ${doc.id}: $e');
          return null;
        }
      })
          .whereType<BookModel>() // Filter out nulls
          .where((book) => book.ownerId != _currentUser!.uid)
          .toList();

      debugPrint('📖 All books updated: ${_allBooks.length} books (filtered for current user)');
      if (_allBooks.isNotEmpty) {
        debugPrint('   First book: ${_allBooks.first.title} by ${_allBooks.first.ownerName}');
      }
      notifyListeners();
    }, onError: (error) {
      debugPrint('❌ Error listening to all books: $error');
    });
  }

  void _listenToMyBooks() {
    if (_currentUser == null) {
      debugPrint('❌ Cannot listen to my books: No current user');
      return;
    }

    debugPrint('👂 Listening to my books for ${_currentUser!.uid}');

    _firestore
        .collection('books')
        .where('ownerId', isEqualTo: _currentUser!.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      debugPrint('📦 Received ${snapshot.docs.length} books for current user from Firestore');

      _myBooks = snapshot.docs
          .map((doc) {
        try {
          return BookModel.fromMap(doc.data(), doc.id);
        } catch (e) {
          debugPrint('❌ Error parsing my book ${doc.id}: $e');
          return null;
        }
      })
          .whereType<BookModel>() // Filter out nulls
          .toList();

      debugPrint('📚 My books updated: ${_myBooks.length} books');
      if (_myBooks.isNotEmpty) {
        debugPrint('   First book: ${_myBooks.first.title}');
      }
      notifyListeners();
    }, onError: (error) {
      debugPrint('❌ Error listening to my books: $error');
    });
  }

  // Add this method to force refresh my books
  Future<void> fetchMyBooks() async {
    if (_currentUser == null) {
      debugPrint('❌ Cannot fetch my books: No current user');
      return;
    }

    try {
      debugPrint('🔄 Manually fetching my books...');
      final snapshot = await _firestore
          .collection('books')
          .where('ownerId', isEqualTo: _currentUser!.uid)
          .orderBy('createdAt', descending: true)
          .get();

      _myBooks = snapshot.docs
          .map((doc) => BookModel.fromMap(doc.data(), doc.id))
          .toList();

      debugPrint('✅ My books fetched: ${_myBooks.length} books');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error fetching my books: $e');
    }
  }

  Future<String?> addBook({
    required String title,
    required String author,
    required BookCondition condition,
    required String imagePath,
  }) async {
    if (_currentUser == null) {
      debugPrint('❌ Cannot add book: User not authenticated');
      return 'User not authenticated';
    }

    try {
      debugPrint('📤 Starting book upload...');
      debugPrint('   Title: $title');
      debugPrint('   Author: $author');
      debugPrint('   Image path: $imagePath');
      debugPrint('   Owner: ${_currentUser!.name} (${_currentUser!.uid})');

      String? imageBase64;
      if (imagePath.isNotEmpty) {
        debugPrint('📸 Converting image to base64...');
        final imageFile = File(imagePath);
        final imageBytes = await imageFile.readAsBytes();

        // Check file size (Firestore has 1MB document limit)
        final fileSizeInMB = imageBytes.length / (1024 * 1024);
        if (fileSizeInMB > 0.8) {
          debugPrint('⚠️ Warning: Image size is ${fileSizeInMB.toStringAsFixed(2)}MB');
          return 'Image is too large. Please use an image smaller than 800KB';
        }

        imageBase64 = base64Encode(imageBytes);
        debugPrint('✅ Image converted to base64 (${imageBytes.length} bytes)');
      }

      final newBook = BookModel(
        id: '',
        title: title,
        author: author,
        condition: condition,
        imageUrl: imageBase64, // Store base64 string instead of URL
        ownerId: _currentUser!.uid,
        ownerName: _currentUser!.name,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore.collection('books').add(newBook.toMap());
      debugPrint('✅ Book added to Firestore with ID: ${docRef.id}');

      return null;
    } on FirebaseException catch (e) {
      debugPrint('❌ Firebase error adding book: ${e.message}');
      return 'Firebase error: ${e.message}';
    } catch (e) {
      debugPrint('❌ Error adding book: $e');
      return e.toString();
    }
  }

  Future<String?> updateBook(BookModel book) async {
    if (_currentUser == null) {
      debugPrint('❌ Cannot update book: User not authenticated');
      return 'User not authenticated';
    }

    try {
      debugPrint('📝 Updating book: ${book.id}');
      await _firestore.collection('books').doc(book.id).update(book.toMap());
      debugPrint('✅ Book updated successfully');
      return null;
    } catch (e) {
      debugPrint('❌ Error updating book: $e');
      return e.toString();
    }
  }

  Future<String?> deleteBook(String bookId) async {
    if (_currentUser == null) {
      debugPrint('❌ Cannot delete book: User not authenticated');
      return 'User not authenticated';
    }

    try {
      debugPrint('🗑️ Deleting book: $bookId');
      await _firestore.collection('books').doc(bookId).delete();
      debugPrint('✅ Book deleted successfully');
      return null;
    } catch (e) {
      debugPrint('❌ Error deleting book: $e');
      return e.toString();
    }
  }

  BookModel? getBookById(String bookId) {
    try {
      return [..._allBooks, ..._myBooks].firstWhere((book) => book.id == bookId);
    } catch (e) {
      debugPrint('❌ Book not found: $bookId');
      return null;
    }
  }
}