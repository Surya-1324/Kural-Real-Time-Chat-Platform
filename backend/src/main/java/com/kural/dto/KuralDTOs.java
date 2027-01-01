package com.kural.dto;

import com.kural.entity.Message;
import com.kural.entity.User;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.*;
import java.time.LocalDateTime;
import java.util.List;

// ─── Auth DTOs ───────────────────────────────────────────────────────────────

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class RegisterRequest {
    @NotBlank private String username;
    @Email @NotBlank private String email;
    @NotBlank @Size(min = 6) private String password;
    private String displayName;
}

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class LoginRequest {
    @NotBlank private String email;
    @NotBlank private String password;
}

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class AuthResponse {
    private String accessToken;
    private String refreshToken;
    private String tokenType = "Bearer";
    private UserDTO user;
}

// ─── User DTOs ────────────────────────────────────────────────────────────────

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class UserDTO {
    private Long id;
    private String username;
    private String email;
    private String displayName;
    private String avatarUrl;
    private User.OnlineStatus onlineStatus;
    private LocalDateTime lastSeen;
}

// ─── Message DTOs ─────────────────────────────────────────────────────────────

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class MessageDTO {
    private Long id;
    private Long roomId;
    private UserDTO sender;
    private String content;
    private Message.MessageType messageType;
    private Message.MessageStatus status;
    private LocalDateTime createdAt;
}

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class SendMessageRequest {
    @NotBlank private String content;
    private Message.MessageType messageType = Message.MessageType.TEXT;
    private Integer ttlSeconds; // disappearing message TTL (null = never)
}

// ─── Room DTOs ────────────────────────────────────────────────────────────────

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class ChatRoomDTO {
    private Long id;
    private String roomName;
    private String roomType;
    private List<UserDTO> members;
    private LocalDateTime createdAt;
}

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class CreateGroupRequest {
    @NotBlank private String roomName;
    private List<Long> memberIds;
}

// ─── WebSocket DTOs ───────────────────────────────────────────────────────────

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class WebSocketMessage {
    private String type; // MESSAGE, TYPING, READ_RECEIPT, PRESENCE
    private Object payload;
}

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class TypingIndicator {
    private Long roomId;
    private Long userId;
    private String username;
    private boolean typing;
}

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class ReadReceiptDTO {
    private Long roomId;
    private Long messageId;
    private Long userId;
}

// ─── Pagination ───────────────────────────────────────────────────────────────

@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder
class PagedResponse<T> {
    private List<T> content;
    private int page;
    private int size;
    private long totalElements;
    private int totalPages;
    private boolean last;
}
