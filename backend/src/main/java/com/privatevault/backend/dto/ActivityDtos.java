package com.privatevault.backend.dto;

import com.privatevault.backend.entity.ShareActivity;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.UUID;

public class ActivityDtos {
    public record ActivityResponse(
            UUID id,
            UUID shareId,
            UUID fileId,
            String eventType,
            Instant occurredAt,
            String visitorName,
            String limitedClientMetadata,
            String outcome
    ) {
        public static ActivityResponse from(ShareActivity activity) {
            return new ActivityResponse(
                    activity.getId(),
                    activity.getShareId(),
                    activity.getFileId(),
                    activity.getEventType(),
                    activity.getOccurredAt(),
                    activity.getVisitorName(),
                    activity.getLimitedClientMetadata(),
                    activity.getOutcome()
            );
        }
    }

    public record PublicActivityRequest(
            @Size(max = 100) String visitorName,
            @Size(max = 255) String limitedClientMetadata,
            @Size(max = 32) String outcome,
            String eventType
    ) {}
}
