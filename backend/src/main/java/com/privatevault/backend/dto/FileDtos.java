package com.privatevault.backend.dto;

import com.privatevault.backend.entity.FileMetadata;

import java.time.Instant;

public class FileDtos {
    public record FileResponse(
            String id,
            String originalFilename,
            String contentType,
            long fileSize,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static FileResponse from(FileMetadata file) {
            return new FileResponse(
                    file.getId().toString(),
                    file.getOriginalFilename(),
                    file.getContentType(),
                    file.getFileSize(),
                    file.getCreatedAt(),
                    file.getUpdatedAt()
            );
        }
    }
}
