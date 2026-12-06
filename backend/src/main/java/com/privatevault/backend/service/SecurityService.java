package com.privatevault.backend.service;

import com.privatevault.backend.dto.SecurityDtos.*;
import com.privatevault.backend.dto.ActivityDtos.PublicActivityRequest;
import com.privatevault.backend.entity.*;
import com.privatevault.backend.exception.ApiException;
import com.privatevault.backend.repository.*;
import com.privatevault.backend.storage.ObjectStorage;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.InputStream;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.List;
import java.util.UUID;

@Service
public class SecurityService {
    private final UserRepository users;
    private final FileMetadataRepository files;
    private final FileShareRepository shares;
    private final VaultRecoveryBackupRepository recoveryBackups;
    private final ObjectStorage storage;
    private final ActivityService activityService;
    private final SecureRandom random = new SecureRandom();

    public SecurityService(UserRepository users, FileMetadataRepository files,
                           FileShareRepository shares,
                           VaultRecoveryBackupRepository recoveryBackups,
                           ObjectStorage storage,
                           ActivityService activityService) {
        this.users = users;
        this.files = files;
        this.shares = shares;
        this.recoveryBackups = recoveryBackups;
        this.storage = storage;
        this.activityService = activityService;
    }

    @Transactional
    public void saveRecoveryBackup(String email, RecoveryBackupRequest request) {
        User user = currentUser(email);
        VaultRecoveryBackup backup = recoveryBackups.findByUser(user).orElse(new VaultRecoveryBackup());
        backup.setUser(user);
        backup.setSalt(request.salt());
        backup.setWrappedVaultKey(request.wrappedVaultKey());
        backup.setKdfParams(request.kdfParams());
        backup.setEncryptionVersion(request.encryptionVersion());
        recoveryBackups.save(backup);
    }

    @Transactional(readOnly = true)
    public RecoveryBackupResponse getRecoveryBackup(String email) {
        User user = currentUser(email);
        VaultRecoveryBackup backup = recoveryBackups.findByUser(user)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Recovery backup not found"));
        return new RecoveryBackupResponse(backup.getSalt(), backup.getWrappedVaultKey(),
                backup.getKdfParams(), backup.getEncryptionVersion(), backup.getCreatedAt());
    }

    @Transactional
    public ShareResponse createShare(String email, UUID fileId, ShareCreateRequest request) {
        User owner = currentUser(email);
        FileMetadata file = files.findByIdAndUser(fileId, owner)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "File not found"));
        if (file.isLegacyPlaintext()) {
            throw new ApiException(HttpStatus.CONFLICT,
                    "Legacy plaintext files cannot be shared securely. Upload a new encrypted copy.");
        }
        byte[] tokenBytes = new byte[32];
        random.nextBytes(tokenBytes);
        String token = Base64.getUrlEncoder().withoutPadding().encodeToString(tokenBytes);

        FileShare share = new FileShare();
        share.setFile(file);
        share.setOwner(owner);
        share.setShareToken(token);
        share.setSalt(request.salt());
        share.setWrappedDek(request.wrappedDek());
        share.setEncryptedFilename(request.encryptedFilename());
        share.setEncryptionVersion(request.encryptionVersion());
        share.setExpiresAt(request.expiresAt());
        share.setMaxDownloads(request.maxDownloads());
        share.setDownloadCount(0);
        share.setRevoked(false);
        share = shares.save(share);
        activityService.recordOwnerEvent(owner, file, share.getId(),
                "SHARE_CREATED", "SUCCESS");
        return toResponse(share);
    }

    @Transactional(readOnly = true)
    public List<ShareResponse> listShares(String email) {
        User owner = currentUser(email);
        return shares.findByOwnerOrderByCreatedAtDesc(owner).stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional
    public void revokeShare(String email, UUID shareId) {
        User owner = currentUser(email);
        FileShare share = shares.findById(shareId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Share not found"));
        if (!share.getOwner().getId().equals(owner.getId())) {
            throw new ApiException(HttpStatus.NOT_FOUND, "Share not found");
        }
        share.setRevoked(true);
        shares.save(share);
        activityService.recordOwnerEvent(owner, share.getFile(), share.getId(),
                "SHARE_REVOKED", "SUCCESS");
    }

    @Transactional
    public PublicShareResponse publicShare(String token) {
        FileShare share = activeShare(token);
        activityService.recordPublic(token, new PublicActivityRequest(
                null, null, "SUCCESS", "SHARE_ACCESSED"));
        return new PublicShareResponse(share.getShareToken(), share.getSalt(),
                share.getWrappedDek(), share.getEncryptedFilename(),
                share.getEncryptionVersion(), share.getExpiresAt());
    }

    @Transactional
    public PublicStoredFile publicDownload(String token) {
        int updated = shares.incrementDownloadIfAllowed(token, Instant.now());
        if (updated != 1) {
            FileShare share = shares.findByShareToken(token)
                    .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Share not found"));
            activityService.recordPublic(token, new PublicActivityRequest(
                    null, null, "INITIATED", "DOWNLOAD_INITIATED"));
            if (share.isRevoked()) {
                throw new ApiException(HttpStatus.GONE, "Share has been revoked");
            }
            if (share.getExpiresAt() != null && share.getExpiresAt().isBefore(Instant.now())) {
                activityService.recordOwnerEvent(share.getOwner(), share.getFile(), share.getId(),
                        "SHARE_EXPIRED", "EXPIRED");
                throw new ApiException(HttpStatus.GONE, "Share has expired");
            }
            throw new ApiException(HttpStatus.GONE, "Share download limit reached");
        }
        FileShare share = shares.findByShareToken(token)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Share not found"));
        try {
            return new PublicStoredFile("application/octet-stream",
                    share.getFile().getEncryptedFileSize() == null
                            ? 0 : share.getFile().getEncryptedFileSize(),
                    storage.download(share.getFile().getStoredObjectKey()));
        } catch (RuntimeException exception) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Unable to retrieve shared file");
        }
    }

    private FileShare activeShare(String token) {
        FileShare share = shares.findByShareToken(token)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Share not found"));
        if (share.isRevoked()) {
            throw new ApiException(HttpStatus.GONE, "Share has been revoked");
        }
        if (share.getExpiresAt() != null && share.getExpiresAt().isBefore(Instant.now())) {
            throw new ApiException(HttpStatus.GONE, "Share has expired");
        }
        return share;
    }

    private User currentUser(String email) {
        return users.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED,
                        "Authenticated user not found"));
    }

    private ShareResponse toResponse(FileShare share) {
        return new ShareResponse(
                share.getId().toString(),
                share.getShareToken(),
                share.getFile().getId().toString(),
                share.getSalt(),
                share.getWrappedDek(),
                share.getEncryptedFilename(),
                share.getEncryptionVersion(),
                share.getExpiresAt(),
                share.getMaxDownloads(),
                share.getDownloadCount(),
                share.isRevoked(),
                share.getCreatedAt()
        );
    }

    public record PublicStoredFile(String contentType, long size, InputStream input) {}
}
