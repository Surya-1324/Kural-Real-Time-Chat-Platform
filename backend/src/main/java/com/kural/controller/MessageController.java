package com.kural.controller;

import com.kural.entity.Message;
import com.kural.repository.UserRepository;
import com.kural.service.MessageService;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.*;
import java.util.Map;

@RestController
@RequestMapping("/api/messages")
@RequiredArgsConstructor
public class MessageController {

    private final MessageService messageService;
    private final UserRepository userRepository;

    @PostMapping("/room/{roomId}")
    public ResponseEntity<?> sendMessage(@PathVariable Long roomId,
                                          @RequestBody Map<String, String> body,
                                          @AuthenticationPrincipal UserDetails userDetails) {
        Long userId = extractUserId(userDetails);
        String content  = body.get("content");
        String typeStr  = body.getOrDefault("messageType", "TEXT");
        String ttlStr   = body.get("ttlSeconds");
        Integer ttl     = (ttlStr != null && !ttlStr.isBlank()) ? Integer.valueOf(ttlStr) : null;
        Message.MessageType type = Message.MessageType.valueOf(typeStr);

        Message message = messageService.sendMessage(userId, roomId, content, type, ttl);
        return ResponseEntity.ok(Map.of(
                "id",        message.getId(),
                "content",   message.getContent(),
                "createdAt", message.getCreatedAt()
        ));
    }

    @GetMapping("/room/{roomId}")
    public ResponseEntity<?> getMessages(@PathVariable Long roomId,
                                          @RequestParam(defaultValue = "0") int page,
                                          @RequestParam(defaultValue = "30") int size,
                                          @AuthenticationPrincipal UserDetails userDetails) {
        Long userId = extractUserId(userDetails);
        Page<Message> messages = messageService.getRoomMessages(roomId, userId, page, size);
        return ResponseEntity.ok(messages);
    }

    @PostMapping("/room/{roomId}/read")
    public ResponseEntity<?> markRead(@PathVariable Long roomId,
                                       @AuthenticationPrincipal UserDetails userDetails) {
        Long userId = extractUserId(userDetails);
        messageService.markAsRead(roomId, userId);
        return ResponseEntity.ok(Map.of("message", "Marked as read"));
    }

    private Long extractUserId(UserDetails userDetails) {
        return userRepository.findByEmail(userDetails.getUsername())
                .orElseThrow(() -> new RuntimeException("User not found"))
                .getId();
    }
}
