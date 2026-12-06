package com.privatevault.backend.controller;

import com.privatevault.backend.dto.FileDtos.FileResponse;
import com.privatevault.backend.service.FileService;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.InputStream;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/files")
public class FileController {
    private final FileService fileService;

    public FileController(FileService fileService) {
        this.fileService = fileService;
    }

    @PostMapping(value = "/upload", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<FileResponse> upload(
            Authentication authentication,
            @RequestParam("file") MultipartFile file,
            @RequestParam(value = "encryptedFilename", required = false) String encryptedFilename,
            @RequestParam(value = "encryptedMetadata", required = false) String encryptedMetadata,
            @RequestParam(value = "wrappedDek", required = false) String wrappedDek,
            @RequestParam(value = "encryptionVersion", required = false) String encryptionVersion) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(fileService.upload(authentication.getName(), file, encryptedFilename,
                        encryptedMetadata, wrappedDek, encryptionVersion));
    }

    @GetMapping
    public List<FileResponse> list(Authentication authentication) {
        return fileService.list(authentication.getName());
    }

    @GetMapping("/{id}")
    public FileResponse get(Authentication authentication, @PathVariable UUID id) {
        return fileService.get(authentication.getName(), id);
    }

    @GetMapping("/{id}/download")
    public void download(Authentication authentication, @PathVariable UUID id,
                         HttpServletResponse response) throws IOException {
        FileService.StoredFile stored = fileService.download(authentication.getName(), id);
        response.setContentType(stored.contentType());
        response.setContentLengthLong(stored.size());
        response.setHeader(HttpHeaders.CONTENT_DISPOSITION,
                "attachment; filename=\"" + stored.filename().replace("\"", "_") + "\"");
        try (InputStream input = stored.input()) {
            input.transferTo(response.getOutputStream());
        }
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(Authentication authentication, @PathVariable UUID id) {
        fileService.delete(authentication.getName(), id);
    }
}
