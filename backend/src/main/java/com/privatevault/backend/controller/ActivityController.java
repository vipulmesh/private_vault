package com.privatevault.backend.controller;

import com.privatevault.backend.dto.ActivityDtos.*;
import com.privatevault.backend.service.ActivityService;
import jakarta.validation.Valid;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.web.PageableDefault;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1")
public class ActivityController {
    private final ActivityService activityService;

    public ActivityController(ActivityService activityService) {
        this.activityService = activityService;
    }

    @GetMapping("/activities")
    public Page<ActivityResponse> accountActivities(
            Authentication authentication,
            @PageableDefault(size = 50) Pageable pageable) {
        return activityService.accountActivities(authentication.getName(), pageable);
    }

    @GetMapping("/files/{fileId}/activities")
    public Page<ActivityResponse> fileActivities(
            Authentication authentication,
            @PathVariable UUID fileId,
            @PageableDefault(size = 50) Pageable pageable) {
        return activityService.fileActivities(authentication.getName(), fileId, pageable);
    }

    @GetMapping("/shares/{shareId}/activities")
    public Page<ActivityResponse> shareActivities(
            Authentication authentication,
            @PathVariable UUID shareId,
            @PageableDefault(size = 50) Pageable pageable) {
        return activityService.shareActivities(authentication.getName(), shareId, pageable);
    }

    @PostMapping("/shares/public/{token}/activity")
    public void recordPublicActivity(@PathVariable String token,
                                     @Valid @RequestBody PublicActivityRequest request) {
        activityService.recordPublic(token, request);
    }
}
