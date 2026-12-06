package com.privatevault.backend.dto;

import com.privatevault.backend.entity.FileMetadata;

import java.time.Instant;

public class FileDtos {
    public record FileResponse(
            String id,
            String originalFilename,
            String contentType,
            long fileSize,
            String encryptedFilename,
            String encryptedMetadata,
            String wrappedDek,
            String encryptionVersion,
            long encryptedFileSize,
            boolean legacyPlaintext,
            Instant createdAt,
            Instant updatedAt
    ) {
        public static FileResponse from(FileMetadata file) {
            return new FileResponse(
                    file.getId().toString(),
                    file.getOriginalFilename(),
                    file.getContentType(),
                    file.getFileSize() == null ? 0 : file.getFileSize(),
                    file.getEncryptedFilename(),
                    file.getEncryptedMetadata(),
                    file.getWrappedDek(),
                    file.getEncryptionVersion(),
                    file.getEncryptedFileSize() == null ? 0 : file.getEncryptedFileSize(),
                    file.isLegacyPlaintext(),
                    file.getCreatedAt(),
                    file.getUpdatedAt()
            );
        }
    }
}
