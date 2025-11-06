import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/book_model.dart';
import '../models/user_model.dart';

class BookProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  UserModel? _currentUser;
  List<BookModel> _allBooks = [];
  List<BookModel> _myBooks = [];

  List<BookModel> get allBooks => _allBooks;
  List<BookModel> get myBooks => _myBooks;

  void updateUser(UserModel? user) {
    _currentUser = user;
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
    _firestore
        .collection('books')
        .where('ownerId', isNotEqualTo: _currentUser!.uid)
        .orderBy('ownerId')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _allBooks = snapshot.docs
          .map((doc) => BookModel.fromMap(doc.data(), doc.id))
          .toList();
      notifyListeners();
    });
  }

  void _listenToMyBooks() {
    _firestore
        .collection('books')
        .where('ownerId', isEqualTo: _currentUser!.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      _myBooks = snapshot.docs
          .map((doc) => BookModel.fromMap(doc.data(), doc.id))
          .toList();
      notifyListeners();
    });
  }

  Future<String?> addBook({
    required String title,
    required String author,
    required BookCondition condition,
    required String imagePath,
  }) async {
    if (_currentUser == null) return 'User not authenticated';

    try {
      String? imageUrl;
      if (imagePath.isNotEmpty) {
        final ref = _storage.ref().child('book_covers/${_uuid.v4()}');
        await ref.putFile(File(imagePath));
        imageUrl = await ref.getDownloadURL();
      }

      final newBook = BookModel(
        id: '',
        title: title,
        author: author,
        condition: condition,
        imageUrl: imageUrl,
        ownerId: _currentUser!.uid,
        ownerName: _currentUser!.name,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('books').add(newBook.toMap());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateBook(BookModel book) async {
    if (_currentUser == null) return 'User not authenticated';

    try {
      await _firestore.collection('books').doc(book.id).update(book.toMap());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteBook(String bookId) async {
    if (_currentUser == null) return 'User not authenticated';

    try {
      await _firestore.collection('books').doc(bookId).delete();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  BookModel? getBookById(String bookId) {
    try {
      return [..._allBooks, ..._myBooks].firstWhere((book) => book.id == bookId);
    } catch (e) {
      return null;
    }
  }
}
