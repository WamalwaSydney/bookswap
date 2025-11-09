import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
// Remove the user_model import if not needed, or keep it if you use UserModel

class ChatProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Chat> _chats = [];
  UserModel? _currentUser;

  List<Chat> get chats => _chats;

  // Add this method to get chat by ID
  Chat? getChatById(String? chatId) {
    if (chatId == null || chatId.isEmpty) {
      debugPrint('❌ Chat ID is null or empty');
      return null;
    }

    try {
      final chat = _chats.firstWhere(
            (chat) => chat.id == chatId,
        orElse: () => Chat(
          id: '',
          participants: [],
          participantNames: {},
          lastMessageTime: DateTime.now(),
        ),
      );

      if (chat.id.isNotEmpty) {
        debugPrint('✅ Found chat with ID: $chatId');
        return chat;
      } else {
        debugPrint('❌ Chat not found with ID: $chatId');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error finding chat: $e');
      return null;
    }
  }

  void updateUser(UserModel? user) {
    _currentUser = user;
    debugPrint('💬 ChatProvider: User updated - ${user?.name ?? "null"}');

    if (user != null) {
      _listenToChats();
    } else {
      _chats = [];
      notifyListeners();
    }
  }

  void _listenToChats() {
    if (_currentUser == null) {
      debugPrint('❌ Cannot listen to chats: No current user');
      return;
    }

    debugPrint('👂 Listening to chats for ${_currentUser!.uid}');

    _firestore
        .collection('chats')
        .where('participants', arrayContains: _currentUser!.uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .listen((snapshot) {
      _chats = snapshot.docs
          .map((doc) => Chat.fromMap(doc.data(), doc.id))
          .toList();
      debugPrint('💬 Chats updated: ${_chats.length} chats');
      notifyListeners();
    }, onError: (error) {
      debugPrint('❌ Error listening to chats: $error');
    });
  }

  Stream<List<Message>> getMessages(String chatId) {
    debugPrint('📨 Getting messages for chat: $chatId');

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      final messages = snapshot.docs
          .map((doc) => Message.fromMap(doc.data(), doc.id))
          .toList();
      debugPrint('📬 Messages loaded: ${messages.length}');
      return messages;
    });
  }

  Future<String?> sendMessage({
    required String chatId,
    required String text,
  }) async {
    if (_currentUser == null) {
      debugPrint('❌ Cannot send message: User not authenticated');
      return 'User not authenticated';
    }

    try {
      debugPrint('📤 Sending message to chat: $chatId');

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

      debugPrint('✅ Message sent successfully');
      return null;
    } on FirebaseException catch (e) {
      debugPrint('❌ Firebase error sending message: ${e.message}');
      return 'Error: ${e.message}';
    } catch (e) {
      debugPrint('❌ Error sending message: $e');
      return e.toString();
    }
  }

  String getOtherUserName(Chat chat) {
    if (_currentUser == null) return 'Unknown User';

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
    try {
      debugPrint('💬 Creating/finding chat between $participant1Name and $participant2Name');

      // Check if chat already exists
      final existingChatsQuery = await _firestore
          .collection('chats')
          .where('participants', arrayContains: participant1Id)
          .get();

      for (var doc in existingChatsQuery.docs) {
        final chatData = doc.data();
        final participants = List<String>.from(chatData['participants'] ?? []);

        if (participants.contains(participant2Id)) {
          debugPrint('✅ Existing chat found: ${doc.id}');
          return doc.id;
        }
      }

      // Create new chat
      debugPrint('📝 Creating new chat...');
      final newChat = Chat(
        id: '',
        participants: [participant1Id, participant2Id],
        participantNames: {
          participant1Id: participant1Name,
          participant2Id: participant2Name,
        },
        lastMessageTime: DateTime.now(),
        lastMessage: null,
      );

      final docRef = await _firestore.collection('chats').add(newChat.toMap());
      debugPrint('✅ New chat created: ${docRef.id}');

      return docRef.id;
    } catch (e) {
      debugPrint('❌ Error creating chat: $e');
      rethrow;
    }
  }
}