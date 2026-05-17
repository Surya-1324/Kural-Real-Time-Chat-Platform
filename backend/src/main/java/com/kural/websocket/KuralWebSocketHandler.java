package com.kural.websocket;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.kural.repository.UserRepository;
import com.kural.security.JwtUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.listener.ChannelTopic;
import org.springframework.data.redis.listener.RedisMessageListenerContainer;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.*;
import org.springframework.web.socket.handler.TextWebSocketHandler;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

@Component
@Slf4j
@RequiredArgsConstructor
public class KuralWebSocketHandler extends TextWebSocketHandler {

    private final JwtUtil jwtUtil;
    private final RedisTemplate<String, Object> redisTemplate;
    private final RedisMessageListenerContainer listenerContainer;
    private final ObjectMapper objectMapper;
    private final UserRepository userRepository;

    // userId -> Set of sessions (multi-device support)
    private final Map<Long, Set<WebSocketSession>> userSessions = new ConcurrentHashMap<>();

    // sessionId -> userId
    private final Map<String, Long> sessionUserMap = new ConcurrentHashMap<>();

    private static final String REDIS_CHANNEL_PREFIX = "kural:room:";
    private static final String PRESENCE_KEY_PREFIX  = "kural:presence:";

    @Override
    public void afterConnectionEstablished(WebSocketSession session) throws Exception {
        String token = extractToken(session);
        if (token == null) {
            session.close(CloseStatus.NOT_ACCEPTABLE);
            return;
        }

        try {
            String email = jwtUtil.extractUsername(token);
            Long userId  = getUserIdFromEmail(email);

            sessionUserMap.put(session.getId(), userId);
            userSessions.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(session);

            // Set presence in Redis with TTL
            redisTemplate.opsForValue().set(PRESENCE_KEY_PREFIX + userId, "ONLINE");

            // Broadcast presence update
            broadcastPresence(userId, "ONLINE");
            log.info("WebSocket connected: user={} session={}", userId, session.getId());

        } catch (Exception e) {
            log.error("Connection auth failed: {}", e.getMessage());
            session.close(CloseStatus.NOT_ACCEPTABLE);
        }
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) throws Exception {
        Long userId = sessionUserMap.get(session.getId());
        if (userId == null) return;

        try {
            Map<String, Object> payload = objectMapper.readValue(message.getPayload(), Map.class);
            String type = (String) payload.get("type");

            switch (type) {
                case "SUBSCRIBE_ROOM"  -> subscribeToRoom(session, userId, payload);
                case "TYPING"          -> broadcastTyping(userId, payload);
                case "READ_RECEIPT"    -> handleReadReceipt(userId, payload);
                default                -> log.warn("Unknown WS message type: {}", type);
            }
        } catch (Exception e) {
            log.error("Error handling WS message: {}", e.getMessage());
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        Long userId = sessionUserMap.remove(session.getId());
        if (userId != null) {
            Set<WebSocketSession> sessions = userSessions.get(userId);
            if (sessions != null) {
                sessions.remove(session);
                if (sessions.isEmpty()) {
                    userSessions.remove(userId);
                    redisTemplate.delete(PRESENCE_KEY_PREFIX + userId);
                    broadcastPresence(userId, "OFFLINE");
                }
            }
        }
        log.info("WebSocket closed: session={}", session.getId());
    }

    public void sendMessageToRoom(Long roomId, Object messagePayload) {
        String channel = REDIS_CHANNEL_PREFIX + roomId;
        redisTemplate.convertAndSend(channel, serializeToJson(messagePayload));
    }

    public void deliverToUser(Long userId, Object payload) {
        Set<WebSocketSession> sessions = userSessions.get(userId);
        if (sessions == null) return;
        String json = serializeToJson(payload);
        sessions.forEach(session -> {
            if (session.isOpen()) {
                try {
                    session.sendMessage(new TextMessage(json));
                } catch (Exception e) {
                    log.error("Failed to send to session {}: {}", session.getId(), e.getMessage());
                }
            }
        });
    }

    public boolean isUserOnline(Long userId) {
        return userSessions.containsKey(userId) && !userSessions.get(userId).isEmpty();
    }

    // ─── Private Helpers ──────────────────────────────────────────────────────

    private void subscribeToRoom(WebSocketSession session, Long userId, Map<String, Object> payload) {
        Long roomId = Long.valueOf(payload.get("roomId").toString());
        String channel = REDIS_CHANNEL_PREFIX + roomId;
        listenerContainer.addMessageListener((message, pattern) -> {
            try {
                String body = new String(message.getBody());
                session.sendMessage(new TextMessage(body));
            } catch (Exception e) {
                log.error("Redis listener error: {}", e.getMessage());
            }
        }, new ChannelTopic(channel));
        log.debug("User {} subscribed to room {}", userId, roomId);
    }

    private void broadcastTyping(Long userId, Map<String, Object> payload) {
        Long roomId = Long.valueOf(payload.get("roomId").toString());
        Map<String, Object> event = Map.of(
                "type", "TYPING",
                "userId", userId,
                "roomId", roomId,
                "typing", payload.getOrDefault("typing", true)
        );
        sendMessageToRoom(roomId, event);
    }

    private void handleReadReceipt(Long userId, Map<String, Object> payload) {
        Long roomId    = Long.valueOf(payload.get("roomId").toString());
        Long messageId = Long.valueOf(payload.get("messageId").toString());
        Map<String, Object> event = Map.of(
                "type", "READ_RECEIPT",
                "userId", userId,
                "roomId", roomId,
                "messageId", messageId
        );
        sendMessageToRoom(roomId, event);
    }

    private void broadcastPresence(Long userId, String status) {
        Map<String, Object> event = Map.of(
                "type", "PRESENCE",
                "userId", userId,
                "status", status
        );
        userSessions.forEach((uid, sessions) -> {
            if (!uid.equals(userId)) {
                sessions.forEach(session -> {
                    if (session.isOpen()) {
                        try {
                            session.sendMessage(new TextMessage(serializeToJson(event)));
                        } catch (Exception ignored) {}
                    }
                });
            }
        });
    }

    private String extractToken(WebSocketSession session) {
        String query = session.getUri() != null ? session.getUri().getQuery() : null;
        if (query != null) {
            for (String param : query.split("&")) {
                String[] kv = param.split("=");
                if (kv.length == 2 && "token".equals(kv[0])) return kv[1];
            }
        }
        return null;
    }

    private Long getUserIdFromEmail(String email) {
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new RuntimeException("User not found: " + email))
                .getId();
    }

    private String serializeToJson(Object obj) {
        try {
            return objectMapper.writeValueAsString(obj);
        } catch (Exception e) {
            return "{}";
        }
    }
}
