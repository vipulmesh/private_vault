package com.privatevault.backend.controller;

import com.privatevault.backend.dto.SecurityDtos.*;
import com.privatevault.backend.service.SecurityService;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.validation.Valid;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.io.IOException;
import java.io.InputStream;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1")
public class SecurityController {
    private final SecurityService securityService;

    public SecurityController(SecurityService securityService) {
        this.securityService = securityService;
    }

    @PutMapping("/vault/recovery")
    public void saveRecovery(Authentication authentication,
                             @Valid @RequestBody RecoveryBackupRequest request) {
        securityService.saveRecoveryBackup(authentication.getName(), request);
    }

    @GetMapping("/vault/recovery")
    public RecoveryBackupResponse getRecovery(Authentication authentication) {
        return securityService.getRecoveryBackup(authentication.getName());
    }

    @PostMapping("/files/{fileId}/shares")
    @ResponseStatus(HttpStatus.CREATED)
    public ShareResponse createShare(Authentication authentication,
                                     @PathVariable UUID fileId,
                                     @Valid @RequestBody ShareCreateRequest request) {
        return securityService.createShare(authentication.getName(), fileId, request);
    }

    @GetMapping("/shares")
    public List<ShareResponse> listShares(Authentication authentication) {
        return securityService.listShares(authentication.getName());
    }

    @PostMapping("/shares/{shareId}/revoke")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void revokeShare(Authentication authentication, @PathVariable UUID shareId) {
        securityService.revokeShare(authentication.getName(), shareId);
    }

    @GetMapping("/shares/public/{token}")
    public PublicShareResponse publicShare(@PathVariable String token) {
        return securityService.publicShare(token);
    }

    @GetMapping("/shares/public/{token}/download")
    public void publicDownload(@PathVariable String token, HttpServletResponse response)
            throws IOException {
        SecurityService.PublicStoredFile stored = securityService.publicDownload(token);
        response.setContentType(stored.contentType());
        response.setContentLengthLong(stored.size());
        response.setHeader(HttpHeaders.CONTENT_DISPOSITION,
                "attachment; filename=\"privatevault-shared-file\"");
        try (InputStream input = stored.input()) {
            input.transferTo(response.getOutputStream());
        }
    }
}
