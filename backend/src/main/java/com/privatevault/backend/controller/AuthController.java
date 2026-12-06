package com.privatevault.backend.controller;

import com.privatevault.backend.dto.AuthDtos.*;
import com.privatevault.backend.service.AuthService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import com.privatevault.backend.entity.RevokedToken;
import com.privatevault.backend.repository.RevokedTokenRepository;
import com.privatevault.backend.security.JwtService;
import jakarta.servlet.http.HttpServletRequest;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {
    private final AuthService authService;
    private final JwtService jwtService;
    private final RevokedTokenRepository revokedTokens;

    public AuthController(AuthService authService, JwtService jwtService,
                          RevokedTokenRepository revokedTokens) {
        this.authService = authService;
        this.jwtService = jwtService;
        this.revokedTokens = revokedTokens;
    }

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(authService.register(request));
    }

    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest request) {
        return authService.login(request);
    }

    @PostMapping("/logout")
    public Map<String, String> logout(HttpServletRequest request) {
        String authorization = request.getHeader("Authorization");
        if (authorization != null && authorization.startsWith("Bearer ")) {
            String token = authorization.substring(7);
            if (jwtService.isValid(token)) {
                revokedTokens.save(new RevokedToken(
                        jwtService.extractTokenId(token),
                        jwtService.extractExpiration(token)));
            }
        }
        return Map.of("message", "Logged out.");
    }
}
