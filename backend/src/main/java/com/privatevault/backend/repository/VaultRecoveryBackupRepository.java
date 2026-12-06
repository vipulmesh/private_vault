package com.privatevault.backend.repository;

import com.privatevault.backend.entity.User;
import com.privatevault.backend.entity.VaultRecoveryBackup;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface VaultRecoveryBackupRepository extends JpaRepository<VaultRecoveryBackup, UUID> {
    Optional<VaultRecoveryBackup> findByUser(User user);
}
