package com.kural.service;

import com.kural.entity.ChatRoom;
import com.kural.entity.Message;
import com.kural.entity.User;
import com.kural.repository.ChatRoomRepository;
import com.kural.repository.MessageRepository;
import com.kural.repository.UserRepository;
import com.kural.websocket.KuralWebSocketHandler;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.scheduling.annotation.Scheduled;
import java.time.LocalDateTime;
import java.util.Map;

@Service
@RequiredArgsConstructor
@Slf4j
public class MessageService {

    private final MessageRepository messageRepository;
    private final ChatRoomRepository chatRoomRepository;
    private final UserRepository userRepository;
    private final KuralWebSocketHandler webSocketHandler;
    private final FirebaseService firebaseService;

    @Transactional
    public Message sendMessage(Long senderId, Long roomId, String content, Message.MessageType type, Integer ttlSeconds) {
        User sender = userRepository.findById(senderId)
                .orElseThrow(() -> new RuntimeException("User not found"));

        ChatRoom room = chatRoomRepository.findById(roomId)
                .orElseThrow(() -> new RuntimeException("Room not found"));

        // Validate membership
        if (chatRoomRepository.isMember(roomId, senderId) == 0) {
            throw new RuntimeException("User is not a member of this room");
        }

        Message message = Message.builder()
                .sender(sender)
                .room(room)
                .content(content)
                .messageType(type)
                .status(Message.MessageStatus.SENT)
                .expiresAt(ttlSeconds != null && ttlSeconds > 0
                        ? LocalDateTime.now().plusSeconds(ttlSeconds) : null)
                .build();

        message = messageRepository.save(message);

        // Broadcast via WebSocket + Redis Pub/Sub
        Map<String, Object> wsPayload = buildMessagePayload(message);
        webSocketHandler.sendMessageToRoom(roomId, wsPayload);

        // Push notification to offline members
        sendPushToOfflineMembers(room, sender, content, message.getId());

        return message;
    }

    @Scheduled(fixedRate = 60000)
    @Transactional
    public void purgeExpiredMessages() {
        messageRepository.deleteByExpiresAtBefore(LocalDateTime.now());
    }

    public Page<Message> getRoomMessages(Long roomId, Long userId, int page, int size) {
        if (chatRoomRepository.isMember(roomId, userId) == 0) {
            throw new RuntimeException("Access denied");
        }
        return messageRepository.findByRoomIdOrderByCreatedAtDesc(
                roomId, PageRequest.of(page, size, Sort.by("createdAt").descending())
        );
    }

    @Transactional
    public void markAsRead(Long roomId, Long userId) {
        messageRepository.markRoomMessagesAsRead(roomId, userId);
        Map<String, Object> event = Map.of(
                "type", "ROOM_READ",
                "roomId", roomId,
                "userId", userId
        );
        webSocketHandler.sendMessageToRoom(roomId, event);
    }

    @Async
    protected void sendPushToOfflineMembers(ChatRoom room, User sender, String content, Long messageId) {
        room.getMembers().forEach(member -> {
            if (!member.getId().equals(sender.getId()) && !webSocketHandler.isUserOnline(member.getId())) {
                if (member.getFcmToken() != null) {
                    firebaseService.sendPushNotification(
                            member.getFcmToken(),
                            sender.getDisplayName(),
                            content,
                            Map.of("roomId", room.getId().toString(), "messageId", messageId.toString())
                    );
                }
            }
        });
    }

    private Map<String, Object> buildMessagePayload(Message message) {
        return Map.of(
                "type",      "NEW_MESSAGE",
                "id",        message.getId(),
                "roomId",    message.getRoom().getId(),
                "senderId",  message.getSender().getId(),
                "sender",    message.getSender().getDisplayName(),
                "content",   message.getContent(),
                "msgType",   message.getMessageType().name(),
                "createdAt", message.getCreatedAt().toString(),
                "expiresAt", message.getExpiresAt() != null
                        ? message.getExpiresAt().toString() : null
        );
    }
}
