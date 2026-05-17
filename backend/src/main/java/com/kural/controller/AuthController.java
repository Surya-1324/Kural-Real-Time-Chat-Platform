package com.kural.controller;

import com.kural.service.AuthService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.Map;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    @PostMapping("/register")
    public ResponseEntity<?> register(@RequestBody Map<String, String> body) {
        Map<String, Object> result = authService.register(
                body.get("username"),
                body.get("email"),
                body.get("password"),
                body.get("displayName")
        );
        return ResponseEntity.ok(result);
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(@RequestBody Map<String, String> body) {
        Map<String, Object> result = authService.login(
                body.get("email"),
                body.get("password")
        );
        return ResponseEntity.ok(result);
    }

    @PutMapping("/fcm-token")
    public ResponseEntity<?> updateFcmToken(@RequestBody Map<String, String> body,
                                             @RequestAttribute("userId") Long userId) {
        authService.updateFcmToken(userId, body.get("fcmToken"));
        return ResponseEntity.ok(Map.of("message", "FCM token updated"));
    }
}
