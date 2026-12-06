package com.privatevault.backend.service;

import com.privatevault.backend.dto.FileDtos.FileResponse;
import com.privatevault.backend.entity.FileMetadata;
import com.privatevault.backend.entity.User;
import com.privatevault.backend.exception.ApiException;
import com.privatevault.backend.repository.FileMetadataRepository;
import com.privatevault.backend.repository.UserRepository;
import com.privatevault.backend.storage.ObjectStorage;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.InputStream;
import java.util.List;
import java.util.UUID;

@Service
public class FileService {
    private final FileMetadataRepository files;
    private final UserRepository users;
    private final ObjectStorage storage;
    private final long maxFileSize;

    public FileService(FileMetadataRepository files, UserRepository users, ObjectStorage storage,
                       @Value("${app.max-file-size}") long maxFileSize) {
        this.files = files;
        this.users = users;
        this.storage = storage;
        this.maxFileSize = maxFileSize;
    }

    public User getCurrentUser(String email) {
        return users.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "Authenticated user not found"));
    }

    @Transactional
    public FileResponse upload(String email, MultipartFile upload,
                               String encryptedFilename, String encryptedMetadata,
                               String wrappedDek, String encryptionVersion) {
        if (upload.isEmpty()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "File is empty");
        }
        if (upload.getSize() > maxFileSize) {
            throw new ApiException(HttpStatus.PAYLOAD_TOO_LARGE, "Uploaded file exceeds the configured size limit");
        }

        User user = getCurrentUser(email);
        String originalName = sanitizeFilename(upload.getOriginalFilename());
        String contentType = upload.getContentType();
        if (contentType == null || contentType.isBlank()) {
            contentType = "application/octet-stream";
        }
        String objectKey = user.getId() + "/" + UUID.randomUUID();

        try (InputStream input = upload.getInputStream()) {
            storage.upload(objectKey, input, upload.getSize(), contentType);
        } catch (IOException exception) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Unable to read the uploaded file");
        } catch (RuntimeException exception) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Object storage is unavailable");
        }

        try {
            FileMetadata metadata = new FileMetadata();
            metadata.setUser(user);
            metadata.setOriginalFilename(originalName);
            metadata.setStoredObjectKey(objectKey);
            metadata.setContentType(contentType);
            metadata.setFileSize(upload.getSize());
            boolean encrypted = encryptedFilename != null && encryptedMetadata != null
                    && wrappedDek != null && encryptionVersion != null;
            if (encrypted) {
                metadata.setOriginalFilename(null);
                metadata.setContentType("application/octet-stream");
                metadata.setFileSize(null);
                metadata.setEncryptedFilename(encryptedFilename);
                metadata.setEncryptedMetadata(encryptedMetadata);
                metadata.setWrappedDek(wrappedDek);
                metadata.setEncryptionVersion(encryptionVersion);
                metadata.setEncryptedFileSize(upload.getSize());
                metadata.setLegacyPlaintext(false);
            } else {
                metadata.setEncryptionVersion("LEGACY_PLAINTEXT");
                metadata.setEncryptedFileSize(upload.getSize());
                metadata.setLegacyPlaintext(true);
            }
            return FileResponse.from(files.save(metadata));
        } catch (RuntimeException exception) {
            storage.delete(objectKey);
            throw exception;
        }
    }

    @Transactional(readOnly = true)
    public List<FileResponse> list(String email) {
        User user = getCurrentUser(email);
        return files.findByUserOrderByCreatedAtDesc(user).stream()
                .map(FileResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public FileResponse get(String email, UUID id) {
        User user = getCurrentUser(email);
        return FileResponse.from(files.findByIdAndUser(id, user)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "File not found")));
    }

    @Transactional(readOnly = true)
    public StoredFile download(String email, UUID id) {
        User user = getCurrentUser(email);
        FileMetadata metadata = files.findByIdAndUser(id, user)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "File not found"));
        try {
            String filename = metadata.isLegacyPlaintext()
                    ? metadata.getOriginalFilename()
                    : "privatevault-" + metadata.getId();
            long size = metadata.isLegacyPlaintext()
                    ? (metadata.getFileSize() == null ? 0 : metadata.getFileSize())
                    : (metadata.getEncryptedFileSize() == null ? 0 : metadata.getEncryptedFileSize());
            String contentType = metadata.isLegacyPlaintext()
                    ? metadata.getContentType()
                    : "application/octet-stream";
            return new StoredFile(filename, contentType, size,
                    storage.download(metadata.getStoredObjectKey()));
        } catch (RuntimeException exception) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Unable to retrieve stored file");
        }
    }

    @Transactional
    public void delete(String email, UUID id) {
        User user = getCurrentUser(email);
        FileMetadata metadata = files.findByIdAndUser(id, user)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "File not found"));
        try {
            storage.delete(metadata.getStoredObjectKey());
        } catch (RuntimeException exception) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Unable to delete stored file");
        }
        files.delete(metadata);
    }

    private String sanitizeFilename(String filename) {
        if (filename == null || filename.isBlank()) {
            return "unnamed-file";
        }
        String name = filename.replace('\\', '/');
        name = name.substring(name.lastIndexOf('/') + 1);
        name = name.replaceAll("[\\p{Cntrl}]", "_").trim();
        if (name.isBlank()) {
            return "unnamed-file";
        }
        return name.length() > 512 ? name.substring(0, 512) : name;
    }

    public record StoredFile(String filename, String contentType, long size, InputStream input) {}
}
