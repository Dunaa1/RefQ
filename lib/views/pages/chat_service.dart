import 'package:cloud_firestore/cloud_firestore.dart';
import 'chat_models.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Generate chat room ID from two user IDs
  String getChatRoomId(String userId1, String userId2) {
    List<String> ids = [userId1, userId2];
    ids.sort();
    return '${ids[0]}_${ids[1]}';
  }

  // Create or get existing chat room
  Future<String> createChatRoom(String currentUserId, String otherUserId) async {
    String chatRoomId = getChatRoomId(currentUserId, otherUserId);

    DocumentSnapshot chatRoom = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .get();

    if (!chatRoom.exists) {
      await _firestore.collection('chatRooms').doc(chatRoomId).set({
        'participants': [currentUserId, otherUserId],
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': '',
        'unreadCount': {
          currentUserId: 0,
          otherUserId: 0,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return chatRoomId;
  }

  // Send a message (with image support)
  Future<void> sendMessage({
    required String chatRoomId,
    required String senderId,
    required String receiverId,
    required String message,
    bool isImage = false, // Add this parameter
  }) async {
    if (message.trim().isEmpty) return;

    print('=== SENDING MESSAGE ===');
    print('Chat Room ID: $chatRoomId');
    print('Sender ID: $senderId');
    print('Receiver ID: $receiverId');
    print('Message: $message');
    print('Is Image: $isImage');
    print('=======================');

    try {
      // Add message to messages subcollection
      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .add({
        'senderId': senderId,
        'receiverId': receiverId,
        'message': message.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'isImage': isImage, // Add this field
      });

      print('✅ Message added to Firestore');

      // Update chat room last message info
      DocumentSnapshot chatRoomDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      Map<String, dynamic> data = chatRoomDoc.data() as Map<String, dynamic>;
      Map<String, int> unreadCount = Map<String, int>.from(data['unreadCount'] ?? {});

      // Increment unread count for receiver
      unreadCount[receiverId] = (unreadCount[receiverId] ?? 0) + 1;

      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'lastMessage': isImage ? '📷 Image' : message.trim(),
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': senderId,
        'unreadCount': unreadCount,
      });

      print('✅ Chat room updated');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  // Get messages stream
  Stream<List<ChatMessage>> getMessages(String chatRoomId) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList();
    });
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String chatRoomId, String currentUserId) async {
    // Get unread messages
    QuerySnapshot unreadMessages = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUserId)
        .where('isRead', isEqualTo: false)
        .get();

    // Mark each as read
    WriteBatch batch = _firestore.batch();
    for (var doc in unreadMessages.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();

    // Reset unread count for current user
    await _firestore.collection('chatRooms').doc(chatRoomId).update({
      'unreadCount.$currentUserId': 0,
    });
  }

  // Get user's chat rooms
  Stream<List<ChatRoom>> getUserChatRooms(String userId) {
    return _firestore
        .collection('chatRooms')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      // Convert to list and sort manually
      List<ChatRoom> chatRooms = snapshot.docs
          .map((doc) => ChatRoom.fromFirestore(doc))
          .toList();

      // Sort by lastMessageTime (most recent first)
      chatRooms.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));

      return chatRooms;
    });
  }

  // Get unread count for a specific chat
  Future<int> getUnreadCount(String chatRoomId, String userId) async {
    DocumentSnapshot doc = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .get();

    if (!doc.exists) return 0;

    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    Map<String, dynamic> unreadCount = data['unreadCount'] ?? {};

    return unreadCount[userId] ?? 0;
  }
}