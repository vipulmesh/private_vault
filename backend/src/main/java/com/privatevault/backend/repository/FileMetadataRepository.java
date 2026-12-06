package com.privatevault.backend.repository;

import com.privatevault.backend.entity.FileMetadata;
import com.privatevault.backend.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface FileMetadataRepository extends JpaRepository<FileMetadata, UUID> {
    List<FileMetadata> findByUserOrderByCreatedAtDesc(User user);
    Optional<FileMetadata> findByIdAndUser(UUID id, User user);
    long countByUser(User user);
}
