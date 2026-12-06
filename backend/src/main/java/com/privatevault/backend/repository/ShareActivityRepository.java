package com.privatevault.backend.repository;

import com.privatevault.backend.entity.ShareActivity;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface ShareActivityRepository extends JpaRepository<ShareActivity, UUID> {
    Page<ShareActivity> findByOwnerIdOrderByOccurredAtDesc(UUID ownerId, Pageable pageable);
    Page<ShareActivity> findByOwnerIdAndFileIdOrderByOccurredAtDesc(
            UUID ownerId, UUID fileId, Pageable pageable);
    Page<ShareActivity> findByOwnerIdAndShareIdOrderByOccurredAtDesc(
            UUID ownerId, UUID shareId, Pageable pageable);
}
