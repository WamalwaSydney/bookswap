import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';

class ChatProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Chat> _chats = [];
  UserModel? _currentUser;

  List<Chat> get chats => _chats;

  void updateUser(UserModel? user) {
    _currentUser = user;
    if (user != null) {
      _listenToChats();
    }
  }

  void _listenToChats() {
    if (_currentUser == null) return;

    _firestore
        .collection('chats')
        .where('participants', arrayContains: _currentUser!.uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .listen((snapshot) {
      _chats = snapshot.docs
          .map((doc) => Chat.fromMap(doc.data(), doc.id))
          .toList();
      notifyListeners();
    });
  }

  Stream<List<Message>> getMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Message.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<String?> sendMessage({
    required String chatId,
    required String text,
  }) async {
    if (_currentUser == null) return 'User not authenticated';

    try {
      final message = Message(
        id: '',
        chatId: chatId,
        senderId: _currentUser!.uid,
        senderName: _currentUser!.name,
        text: text,
        timestamp: DateTime.now(),
      );

      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add(message.toMap());

      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': text,
        'lastMessageTime': DateTime.now().toIso8601String(),
      });

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  String getOtherUserName(Chat chat) {
    final otherUserId = chat.participants.firstWhere(
      (id) => id != _currentUser?.uid,
      orElse: () => '',
    );
    return chat.participantNames[otherUserId] ?? 'Unknown User';
  }

  Future<String> createChat({
    required String participant1Id,
    required String participant1Name,
    required String participant2Id,
    required String participant2Name,
  }) async {
    // Check if chat already exists
    final existingChat = _chats.firstWhere(
      (chat) =>
          chat.participants.contains(participant1Id) &&
          chat.participants.contains(participant2Id),
      orElse: () => Chat(
        id: '',
        participants: [],
        participantNames: {},
        lastMessageTime: DateTime.now(),
      ),
    );

    if (existingChat.id.isNotEmpty) {
      return existingChat.id;
    }

    // Create new chat
    final newChat = Chat(
      id: '',
      participants: [participant1Id, participant2Id],
      participantNames: {
        participant1Id: participant1Name,
        participant2Id: participant2Name,
      },
      lastMessageTime: DateTime.now(),
    );

    final docRef = await _firestore.collection('chats').add(newChat.toMap());
    return docRef.id;
  }
}
