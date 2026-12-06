package com.privatevault.backend.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.time.Instant;

public class SecurityDtos {
    public record RecoveryBackupRequest(
            @NotBlank String salt,
            @NotBlank String wrappedVaultKey,
            @NotBlank String kdfParams,
            @NotBlank String encryptionVersion
    ) {}

    public record RecoveryBackupResponse(
            String salt,
            String wrappedVaultKey,
            String kdfParams,
            String encryptionVersion,
            Instant createdAt
    ) {}

    public record ShareCreateRequest(
            @NotBlank String salt,
            @NotBlank String wrappedDek,
            @NotBlank String encryptedFilename,
            @NotBlank String encryptionVersion,
            Instant expiresAt,
            Integer maxDownloads
    ) {}

    public record ShareResponse(
            String id,
            String shareToken,
            String fileId,
            String salt,
            String wrappedDek,
            String encryptedFilename,
            String encryptionVersion,
            Instant expiresAt,
            Integer maxDownloads,
            int downloadCount,
            boolean revoked,
            Instant createdAt
    ) {}

    public record PublicShareResponse(
            String shareToken,
            String salt,
            String wrappedDek,
            String encryptedFilename,
            String encryptionVersion,
            Instant expiresAt
    ) {}
}
