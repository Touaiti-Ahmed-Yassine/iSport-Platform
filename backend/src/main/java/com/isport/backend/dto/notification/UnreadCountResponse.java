package com.isport.backend.dto.notification;

/**
 * Response payload for the unread notification badge counter (US-24).
 */
public record UnreadCountResponse(long unreadCount) {
}
