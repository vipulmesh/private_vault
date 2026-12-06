package com.privatevault.backend.entity;

import jakarta.persistence.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "share_activity")
public class ShareActivity {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "share_id")
    private UUID shareId;

    @Column(name = "file_id")
    private UUID fileId;

    @Column(name = "owner_id", nullable = false)
    private UUID ownerId;

    @Column(name = "event_type", nullable = false, length = 64)
    private String eventType;

    @Column(name = "occurred_at", nullable = false)
    private Instant occurredAt;

    @Column(name = "visitor_name", length = 100)
    private String visitorName;

    @Column(name = "limited_client_metadata", length = 255)
    private String limitedClientMetadata;

    @Column(nullable = false, length = 32)
    private String outcome;

    @PrePersist
    void onCreate() {
        if (occurredAt == null) occurredAt = Instant.now();
    }

    public UUID getId() { return id; }
    public UUID getShareId() { return shareId; }
    public void setShareId(UUID shareId) { this.shareId = shareId; }
    public UUID getFileId() { return fileId; }
    public void setFileId(UUID fileId) { this.fileId = fileId; }
    public UUID getOwnerId() { return ownerId; }
    public void setOwnerId(UUID ownerId) { this.ownerId = ownerId; }
    public String getEventType() { return eventType; }
    public void setEventType(String eventType) { this.eventType = eventType; }
    public Instant getOccurredAt() { return occurredAt; }
    public String getVisitorName() { return visitorName; }
    public void setVisitorName(String visitorName) { this.visitorName = visitorName; }
    public String getLimitedClientMetadata() { return limitedClientMetadata; }
    public void setLimitedClientMetadata(String limitedClientMetadata) {
        this.limitedClientMetadata = limitedClientMetadata;
    }
    public String getOutcome() { return outcome; }
    public void setOutcome(String outcome) { this.outcome = outcome; }
}
