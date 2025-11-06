import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String receiverId;
  final String message;
  final DateTime timestamp;
  final bool isRead;
  final bool isEdited; // ✅ Added field

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    this.isEdited = false, // ✅ Added default value
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Handle timestamp - it might be null for newly created messages
    DateTime messageTime;
    if (data['timestamp'] != null) {
      messageTime = (data['timestamp'] as Timestamp).toDate();
    } else {
      messageTime = DateTime.now();
    }

    return ChatMessage(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '',
      message: data['message'] ?? '',
      timestamp: messageTime,
      isRead: data['isRead'] ?? false,
      isEdited: data['isEdited'] ?? false, // ✅ Added field
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'message': message,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'isEdited': isEdited, // ✅ Added field
    };
  }
}

class ChatRoom {
  final String id;
  final List<String> participants;
  final String lastMessage;
  final DateTime lastMessageTime;
  final String lastSenderId;
  final Map<String, int> unreadCount;

  ChatRoom({
    required this.id,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastSenderId,
    required this.unreadCount,
  });

  factory ChatRoom.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Handle timestamp - it might be null for newly created chat rooms
    DateTime lastTime;
    if (data['lastMessageTime'] != null) {
      try {
        lastTime = (data['lastMessageTime'] as Timestamp).toDate();
      } catch (e) {
        print('Error parsing timestamp: $e');
        lastTime = DateTime.now();
      }
    } else {
      lastTime = DateTime.now();
    }

    // Handle unreadCount safely
    Map<String, int> unreadCountMap = {};
    if (data['unreadCount'] != null) {
      try {
        Map<String, dynamic> rawMap = Map<String, dynamic>.from(data['unreadCount']);
        rawMap.forEach((key, value) {
          unreadCountMap[key] = (value is int) ? value : 0;
        });
      } catch (e) {
        print('Error parsing unreadCount: $e');
      }
    }

    return ChatRoom(
      id: doc.id,
      participants: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: lastTime,
      lastSenderId: data['lastSenderId'] ?? '',
      unreadCount: unreadCountMap,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageTime': Timestamp.fromDate(lastMessageTime),
      'lastSenderId': lastSenderId,
      'unreadCount': unreadCount,
    };
  }
}