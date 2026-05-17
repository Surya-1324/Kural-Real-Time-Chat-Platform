package com.kural.controller;

import com.kural.entity.User;
import com.kural.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/users")
@RequiredArgsConstructor
public class UserController {

    private final UserRepository userRepository;

    @GetMapping("/search")
    public ResponseEntity<?> searchUsers(@RequestParam String query,
                                          @AuthenticationPrincipal UserDetails userDetails) {
        Long currentUserId = resolveUserId(userDetails);
        List<User> users = userRepository.searchUsers(query, currentUserId);
        List<Map<String, Object>> result = users.stream().map(u -> Map.<String, Object>of(
                "id",           u.getId(),
                "username",     u.getUsername(),
                "displayName",  u.getDisplayName() != null ? u.getDisplayName() : u.getUsername(),
                "avatarUrl",    u.getAvatarUrl() != null ? u.getAvatarUrl() : "",
                "onlineStatus", u.getOnlineStatus().name()
        )).collect(Collectors.toList());
        return ResponseEntity.ok(result);
    }

    @GetMapping("/me")
    public ResponseEntity<?> getProfile(@AuthenticationPrincipal UserDetails userDetails) {
        String email = userDetails.getUsername();
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new RuntimeException("User not found"));
        return ResponseEntity.ok(Map.of(
                "id",          user.getId(),
                "username",    user.getUsername(),
                "email",       user.getEmail(),
                "displayName", user.getDisplayName(),
                "avatarUrl",   user.getAvatarUrl() != null ? user.getAvatarUrl() : "",
                "role",        user.getRole().name(),
                "onlineStatus",user.getOnlineStatus().name()
        ));
    }

    @PutMapping("/me")
    public ResponseEntity<?> updateProfile(@RequestBody Map<String, String> body,
                                            @AuthenticationPrincipal UserDetails userDetails) {
        String email = userDetails.getUsername();
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new RuntimeException("User not found"));

        if (body.containsKey("displayName")) user.setDisplayName(body.get("displayName"));
        if (body.containsKey("avatarUrl"))   user.setAvatarUrl(body.get("avatarUrl"));

        userRepository.save(user);
        return ResponseEntity.ok(Map.of("message", "Profile updated"));
    }

    private Long resolveUserId(UserDetails userDetails) {
        return userRepository.findByEmail(userDetails.getUsername())
                .map(User::getId)
                .orElse(0L);
    }
}
