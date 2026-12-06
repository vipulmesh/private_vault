package com.privatevault.backend.controller;

import com.privatevault.backend.dto.DashboardDtos.DashboardResponse;
import com.privatevault.backend.repository.FileMetadataRepository;
import com.privatevault.backend.repository.FileShareRepository;
import com.privatevault.backend.repository.ShareActivityRepository;
import com.privatevault.backend.repository.UserRepository;
import com.privatevault.backend.entity.User;
import com.privatevault.backend.exception.ApiException;
import com.privatevault.backend.dto.ActivityDtos.ActivityResponse;
import com.privatevault.backend.dto.FileDtos.FileResponse;
import com.privatevault.backend.dto.DashboardDtos.ShareSummary;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/dashboard")
public class DashboardController {
    private final UserRepository users;
    private final FileMetadataRepository files;
    private final FileShareRepository shares;
    private final ShareActivityRepository activities;
    private final Long storageQuota;

    public DashboardController(UserRepository users,
                               FileMetadataRepository files,
                               FileShareRepository shares,
                               ShareActivityRepository activities,
                               @Value("${app.storage-quota:}") String storageQuota) {
        this.users = users;
        this.files = files;
        this.shares = shares;
        this.activities = activities;
        this.storageQuota = storageQuota == null || storageQuota.isBlank()
                ? null
                : Long.parseLong(storageQuota);
    }

    @GetMapping
    public DashboardResponse dashboard(Authentication authentication) {
        User owner = users.findByEmailIgnoreCase(authentication.getName())
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED,
                        "Authenticated user not found"));
        var ownedFiles = files.findByUserOrderByCreatedAtDesc(owner);
        long storageUsed = ownedFiles.stream()
                .mapToLong(file -> file.isLegacyPlaintext()
                        ? (file.getFileSize() == null ? 0 : file.getFileSize())
                        : (file.getEncryptedFileSize() == null
                                ? 0 : file.getEncryptedFileSize()))
                .sum();
        List<FileResponse> recentFiles = ownedFiles.stream()
                .limit(5)
                .map(FileResponse::from)
                .toList();
        List<ShareSummary> recentShares = shares.findByOwnerOrderByCreatedAtDesc(owner)
                .stream()
                .limit(5)
                .map(share -> new ShareSummary(
                        share.getId().toString(),
                        share.getFile().getId().toString(),
                        share.getShareToken(),
                        share.isRevoked(),
                        share.getExpiresAt(),
                        share.getCreatedAt()))
                .toList();
        List<ActivityResponse> recentActivity =
                activities.findByOwnerIdOrderByOccurredAtDesc(
                                owner.getId(), PageRequest.of(0, 10))
                        .map(ActivityResponse::from)
                        .getContent();
        long available = storageQuota == null
                ? 0
                : Math.max(0, storageQuota - storageUsed);
        return new DashboardResponse(
                storageUsed,
                storageQuota,
                storageQuota == null ? 0 : available,
                ownedFiles.size(),
                0,
                recentFiles,
                recentShares,
                recentActivity
        );
    }
}
