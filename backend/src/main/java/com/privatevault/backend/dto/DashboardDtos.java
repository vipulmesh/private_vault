package com.privatevault.backend.dto;

import java.util.List;

public class DashboardDtos {
    public record DashboardResponse(
            long storageUsed,
            Long storageQuota,
            long availableStorage,
            long totalFiles,
            long totalFolders,
            List<FileDtos.FileResponse> recentFiles,
            List<ShareSummary> recentShares,
            List<ActivityDtos.ActivityResponse> recentActivity
    ) {}

    public record ShareSummary(
            String id,
            String fileId,
            String shareToken,
            boolean revoked,
            java.time.Instant expiresAt,
            java.time.Instant createdAt
    ) {}
}
