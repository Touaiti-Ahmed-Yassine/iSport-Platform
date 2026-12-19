package com.isport.backend.dto.notification;

import com.isport.backend.entity.Notification;
import com.isport.backend.entity.NotificationType;

import java.time.LocalDateTime;

/**
 * API representation of a notification returned to the authenticated recipient.
 * ASSUMPTION - confirm with US-23 owner & frontend/mobile teammates: exact JSON field names.
 */
public record NotificationResponse(
        Long id,
        NotificationType type,
        Long eventId,
        String eventTitle,
        Long senderId,
        String senderLogin,
        String messagePreview,
        boolean read,
        LocalDateTime createdAt
) {
    public static NotificationResponse from(Notification notification) {
        return new NotificationResponse(
                notification.getId(),
                notification.getType(),
                notification.getEvent() != null ? notification.getEvent().getId() : null,
                notification.getEvent() != null ? notification.getEvent().getTitre() : null,
                notification.getSender() != null ? notification.getSender().getId() : null,
                notification.getSender() != null ? notification.getSender().getLogin() : null,
                notification.getMessagePreview(),
                notification.isRead(),
                notification.getCreatedAt()
        );
    }
}
