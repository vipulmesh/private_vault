package com.privatevault.backend.repository;

import com.privatevault.backend.entity.FileShare;
import com.privatevault.backend.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface FileShareRepository extends JpaRepository<FileShare, UUID> {
    Optional<FileShare> findByShareToken(String shareToken);
    List<FileShare> findByOwnerOrderByCreatedAtDesc(User owner);
    @Modifying
    @Query("""
        update FileShare s set s.downloadCount = s.downloadCount + 1
        where s.shareToken = :token
          and s.revoked = false
          and (s.expiresAt is null or s.expiresAt > :now)
          and (s.maxDownloads is null or s.downloadCount < s.maxDownloads)
        """)
    int incrementDownloadIfAllowed(@Param("token") String token,
                                   @Param("now") java.time.Instant now);
}
