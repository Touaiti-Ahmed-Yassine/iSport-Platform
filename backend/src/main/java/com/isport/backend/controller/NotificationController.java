package com.isport.backend.controller;

import com.isport.backend.dto.notification.NotificationResponse;
import com.isport.backend.dto.notification.UnreadCountResponse;
import com.isport.backend.service.NotificationService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Map;

/**
 * REST endpoints for notifications (US-22 & US-24).
 * All routes require a valid JWT token via SecurityConfig.anyRequest().authenticated().
 *
 * ASSUMPTION - confirm with US-23 owner & Amine: exact URL paths and JSON payloads.
 */
@RestController
@RequestMapping("/api/notifications")
public class NotificationController {

    private final NotificationService notificationService;

    public NotificationController(NotificationService notificationService) {
        this.notificationService = notificationService;
    }

    /**
     * US-22: List notifications for the authenticated user.
     */
    @GetMapping
    public List<NotificationResponse> getMyNotifications() {
        return notificationService.getMyNotifications();
    }

    /**
     * US-24: Get unread notification count for the authenticated user.
     */
    @GetMapping("/unread-count")
    public UnreadCountResponse getMyUnreadCount() {
        return notificationService.getMyUnreadCount();
    }

    /**
     * US-24: Mark a single notification as read (owner only).
     */
    @PatchMapping("/{id}/read")
    public NotificationResponse markAsRead(@PathVariable Long id) {
        return notificationService.markAsRead(id);
    }

    /**
     * US-24: Mark all notifications of the authenticated user as read.
     */
    @PatchMapping("/read-all")
    public Map<String, Integer> markAllAsRead() {
        int updatedCount = notificationService.markAllAsRead();
        return Map.of("updatedCount", updatedCount);
    }

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, Object>> handleResponseStatus(ResponseStatusException ex) {
        return ResponseEntity.status(ex.getStatusCode())
                .body(Map.of("message", ex.getReason() != null ? ex.getReason() : ex.getMessage()));
    }
}
