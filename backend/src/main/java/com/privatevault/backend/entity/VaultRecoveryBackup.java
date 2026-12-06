package com.privatevault.backend.entity;

import jakarta.persistence.*;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "vault_recovery_backups")
public class VaultRecoveryBackup {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false, unique = true)
    private User user;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String salt;

    @Column(name = "wrapped_vault_key", nullable = false, columnDefinition = "TEXT")
    private String wrappedVaultKey;

    @Column(name = "kdf_params", nullable = false, columnDefinition = "TEXT")
    private String kdfParams;

    @Column(name = "encryption_version", nullable = false, length = 32)
    private String encryptionVersion;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @PrePersist
    void onCreate() {
        createdAt = Instant.now();
        updatedAt = createdAt;
    }

    @PreUpdate
    void onUpdate() {
        updatedAt = Instant.now();
    }

    public UUID getId() { return id; }
    public User getUser() { return user; }
    public void setUser(User user) { this.user = user; }
    public String getSalt() { return salt; }
    public void setSalt(String salt) { this.salt = salt; }
    public String getWrappedVaultKey() { return wrappedVaultKey; }
    public void setWrappedVaultKey(String wrappedVaultKey) { this.wrappedVaultKey = wrappedVaultKey; }
    public String getKdfParams() { return kdfParams; }
    public void setKdfParams(String kdfParams) { this.kdfParams = kdfParams; }
    public String getEncryptionVersion() { return encryptionVersion; }
    public void setEncryptionVersion(String encryptionVersion) { this.encryptionVersion = encryptionVersion; }
    public Instant getCreatedAt() { return createdAt; }
}
