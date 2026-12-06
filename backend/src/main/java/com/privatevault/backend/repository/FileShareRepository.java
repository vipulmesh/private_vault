package com.privatevault.backend.repository;

import com.privatevault.backend.entity.FileShare;
import com.privatevault.backend.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface FileShareRepository extends JpaRepository<FileShare, UUID> {
    Optional<FileShare> findByShareToken(String shareToken);
    List<FileShare> findByOwnerOrderByCreatedAtDesc(User owner);
}
