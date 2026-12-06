package com.privatevault.backend.entity;

import jakarta.persistence.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "file_metadata", indexes = {
        @Index(name = "idx_file_metadata_user", columnList = "user_id"),
        @Index(name = "idx_file_metadata_created", columnList = "created_at")
})
public class FileMetadata {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @Column(name = "original_filename", length = 512)
    private String originalFilename;

    @Column(name = "stored_object_key", nullable = false, unique = true, length = 1024)
    private String storedObjectKey;

    @Column(name = "content_type", length = 255)
    private String contentType;

    @Column(name = "file_size")
    private Long fileSize;

    @Column(name = "encrypted_filename", columnDefinition = "TEXT")
    private String encryptedFilename;

    @Column(name = "encrypted_metadata", columnDefinition = "TEXT")
    private String encryptedMetadata;

    @Column(name = "wrapped_dek", columnDefinition = "TEXT")
    private String wrappedDek;

    @Column(name = "encryption_version", length = 32)
    private String encryptionVersion;

    @Column(name = "encrypted_file_size")
    private Long encryptedFileSize;

    @Column(name = "legacy_plaintext", nullable = false)
    private boolean legacyPlaintext;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @PrePersist
    void onCreate() {
        Instant now = Instant.now();
        createdAt = now;
        updatedAt = now;
    }

    @PreUpdate
    void onUpdate() {
        updatedAt = Instant.now();
    }

    public UUID getId() { return id; }
    public User getUser() { return user; }
    public void setUser(User user) { this.user = user; }
    public String getOriginalFilename() { return originalFilename; }
    public void setOriginalFilename(String originalFilename) { this.originalFilename = originalFilename; }
    public String getStoredObjectKey() { return storedObjectKey; }
    public void setStoredObjectKey(String storedObjectKey) { this.storedObjectKey = storedObjectKey; }
    public String getContentType() { return contentType; }
    public void setContentType(String contentType) { this.contentType = contentType; }
    public Long getFileSize() { return fileSize; }
    public void setFileSize(Long fileSize) { this.fileSize = fileSize; }
    public String getEncryptedFilename() { return encryptedFilename; }
    public void setEncryptedFilename(String encryptedFilename) { this.encryptedFilename = encryptedFilename; }
    public String getEncryptedMetadata() { return encryptedMetadata; }
    public void setEncryptedMetadata(String encryptedMetadata) { this.encryptedMetadata = encryptedMetadata; }
    public String getWrappedDek() { return wrappedDek; }
    public void setWrappedDek(String wrappedDek) { this.wrappedDek = wrappedDek; }
    public String getEncryptionVersion() { return encryptionVersion; }
    public void setEncryptionVersion(String encryptionVersion) { this.encryptionVersion = encryptionVersion; }
    public Long getEncryptedFileSize() { return encryptedFileSize; }
    public void setEncryptedFileSize(Long encryptedFileSize) { this.encryptedFileSize = encryptedFileSize; }
    public boolean isLegacyPlaintext() { return legacyPlaintext; }
    public void setLegacyPlaintext(boolean legacyPlaintext) { this.legacyPlaintext = legacyPlaintext; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
}
