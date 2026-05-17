package com.kural.controller;

import com.kural.entity.ChatRoom;
import com.kural.repository.UserRepository;
import com.kural.service.ChatRoomService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/rooms")
@RequiredArgsConstructor
public class ChatRoomController {

    private final ChatRoomService chatRoomService;
    private final UserRepository userRepository;

    @GetMapping
    public ResponseEntity<List<ChatRoom>> getMyRooms(@AuthenticationPrincipal UserDetails userDetails) {
        Long userId = extractUserId(userDetails);
        return ResponseEntity.ok(chatRoomService.getUserRooms(userId));
    }

    @PostMapping("/direct/{targetUserId}")
    public ResponseEntity<?> openDirect(@PathVariable Long targetUserId,
                                         @AuthenticationPrincipal UserDetails userDetails) {
        Long userId = extractUserId(userDetails);
        ChatRoom room = chatRoomService.getOrCreateDirectRoom(userId, targetUserId);
        return ResponseEntity.ok(Map.of("roomId", room.getId(), "type", "DIRECT"));
    }

    @PostMapping("/group")
    public ResponseEntity<?> createGroup(@RequestBody Map<String, Object> body,
                                          @AuthenticationPrincipal UserDetails userDetails) {
        Long userId    = extractUserId(userDetails);
        String name    = (String) body.get("roomName");
        List<Long> ids = ((List<Integer>) body.get("memberIds")).stream().map(Long::valueOf).toList();

        ChatRoom room = chatRoomService.createGroupRoom(userId, name, ids);
        return ResponseEntity.ok(Map.of("roomId", room.getId(), "roomName", room.getRoomName()));
    }

    @PostMapping("/{roomId}/members/{userId}")
    public ResponseEntity<?> addMember(@PathVariable Long roomId, @PathVariable Long userId) {
        chatRoomService.addMember(roomId, userId);
        return ResponseEntity.ok(Map.of("message", "Member added"));
    }

    private Long extractUserId(UserDetails userDetails) {
        return userRepository.findByEmail(userDetails.getUsername())
                .orElseThrow(() -> new RuntimeException("User not found"))
                .getId();
    }
}
