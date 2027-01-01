// ─── User Model ───────────────────────────────────────────────────────────────

class UserModel {
  final int id;
  final String username;
  final String email;
  final String displayName;
  final String? avatarUrl;
  final String onlineStatus;
  final DateTime? lastSeen;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    this.avatarUrl,
    this.onlineStatus = 'OFFLINE',
    this.lastSeen,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'],
        username: json['username'],
        email: json['email'],
        displayName: json['displayName'] ?? json['username'],
        avatarUrl: json['avatarUrl'],
        onlineStatus: json['onlineStatus'] ?? 'OFFLINE',
        lastSeen: json['lastSeen'] != null ? DateTime.parse(json['lastSeen']) : null,
      );

  bool get isOnline => onlineStatus == 'ONLINE';
}

// ─── Message Model ────────────────────────────────────────────────────────────

class MessageModel {
  final int id;
  final int roomId;
  final int senderId;
  final String senderName;
  final String content;
  final String messageType;
  final String status;
  final DateTime createdAt;
  final DateTime? expiresAt;

  MessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.messageType = 'TEXT',
    this.status = 'SENT',
    required this.createdAt,
    this.expiresAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
        id: json['id'],
        roomId: json['roomId'],
        senderId: json['senderId'],
        senderName: json['sender'] ?? '',
        content: json['content'],
        messageType: json['msgType'] ?? 'TEXT',
        status: json['status'] ?? 'SENT',
        createdAt: DateTime.parse(json['createdAt']),
        expiresAt: json['expiresAt'] != null ? DateTime.parse(json['expiresAt']) : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'roomId': roomId,
        'senderId': senderId,
        'sender': senderName,
        'content': content,
        'msgType': messageType,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt?.toIso8601String(),
      };

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  String get ttlLabel {
    if (expiresAt == null) return '';
    final diff = expiresAt!.difference(DateTime.now());
    if (diff.isNegative) return 'Disappeared';
    if (diff.inSeconds < 60) return 'Disappears in ${diff.inSeconds}s';
    final mins = diff.inMinutes;
    if (mins < 60) return 'Disappears in ${mins}m';
    return 'Disappears in ${(diff.inHours / 60).round()}h';
  }
}

// ─── ChatRoom Model ───────────────────────────────────────────────────────────

class ChatRoomModel {
  final int id;
  final String? roomName;
  final String roomType;
  final List<UserModel> members;
  final MessageModel? lastMessage;
  final DateTime createdAt;

  ChatRoomModel({
    required this.id,
    this.roomName,
    required this.roomType,
    this.members = const [],
    this.lastMessage,
    required this.createdAt,
  });

  factory ChatRoomModel.fromJson(Map<String, dynamic> json) => ChatRoomModel(
        id: json['id'],
        roomName: json['roomName'],
        roomType: json['roomType'] ?? 'DIRECT',
        members: (json['members'] as List? ?? [])
            .map((m) => UserModel.fromJson(m))
            .toList(),
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
      );

  String displayName(int currentUserId) {
    if (roomType == 'GROUP') return roomName ?? 'Group';
    final other = members.firstWhere(
      (m) => m.id != currentUserId,
      orElse: () => members.first,
    );
    return other.displayName;
  }
}
