package com.privatevault.backend.service;

import com.privatevault.backend.dto.ActivityDtos.*;
import com.privatevault.backend.entity.FileMetadata;
import com.privatevault.backend.entity.FileShare;
import com.privatevault.backend.entity.ShareActivity;
import com.privatevault.backend.entity.User;
import com.privatevault.backend.exception.ApiException;
import com.privatevault.backend.repository.*;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Set;
import java.util.UUID;

@Service
public class ActivityService {
    private final UserRepository users;
    private final FileMetadataRepository files;
    private final FileShareRepository shares;
    private final ShareActivityRepository activities;

    private static final Set<String> PUBLIC_EVENTS = Set.of(
            "SHARE_ACCESSED",
            "PASSWORD_VERIFIED",
            "PASSWORD_VERIFICATION_FAILED",
            "DOWNLOAD_INITIATED"
    );

    public ActivityService(UserRepository users, FileMetadataRepository files,
                           FileShareRepository shares,
                           ShareActivityRepository activities) {
        this.users = users;
        this.files = files;
        this.shares = shares;
        this.activities = activities;
    }

    @Transactional(readOnly = true)
    public Page<ActivityResponse> accountActivities(String email, Pageable pageable) {
        User owner = currentUser(email);
        return activities.findByOwnerIdOrderByOccurredAtDesc(owner.getId(), pageable)
                .map(ActivityResponse::from);
    }

    @Transactional(readOnly = true)
    public Page<ActivityResponse> fileActivities(String email, UUID fileId, Pageable pageable) {
        User owner = currentUser(email);
        files.findByIdAndUser(fileId, owner)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "File not found"));
        return activities.findByOwnerIdAndFileIdOrderByOccurredAtDesc(
                        owner.getId(), fileId, pageable)
                .map(ActivityResponse::from);
    }

    @Transactional(readOnly = true)
    public Page<ActivityResponse> shareActivities(String email, UUID shareId, Pageable pageable) {
        User owner = currentUser(email);
        FileShare share = shares.findById(shareId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Share not found"));
        if (!share.getOwner().getId().equals(owner.getId())) {
            throw new ApiException(HttpStatus.NOT_FOUND, "Share not found");
        }
        return activities.findByOwnerIdAndShareIdOrderByOccurredAtDesc(
                        owner.getId(), shareId, pageable)
                .map(ActivityResponse::from);
    }

    @Transactional
    public void recordPublic(String token, PublicActivityRequest request) {
        if (!PUBLIC_EVENTS.contains(request.eventType())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Invalid activity event");
        }
        FileShare share = shares.findByShareToken(token)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Share not found"));
        if (share.isRevoked()) {
            throw new ApiException(HttpStatus.GONE, "Share has been revoked");
        }
        ShareActivity activity = new ShareActivity();
        activity.setShareId(share.getId());
        activity.setFileId(share.getFile().getId());
        activity.setOwnerId(share.getOwner().getId());
        activity.setEventType(request.eventType());
        activity.setVisitorName(request.visitorName());
        activity.setLimitedClientMetadata(request.limitedClientMetadata());
        activity.setOutcome(request.outcome() == null ? "REPORTED" : request.outcome());
        activities.save(activity);
    }

    @Transactional
    public void recordOwnerEvent(User owner, FileMetadata file, UUID shareId,
                                 String eventType, String outcome) {
        ShareActivity activity = new ShareActivity();
        activity.setShareId(shareId);
        activity.setFileId(file.getId());
        activity.setOwnerId(owner.getId());
        activity.setEventType(eventType);
        activity.setOutcome(outcome);
        activities.save(activity);
    }

    private User currentUser(String email) {
        return users.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED,
                        "Authenticated user not found"));
    }
}
