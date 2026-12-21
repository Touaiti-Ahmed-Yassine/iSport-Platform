package com.isport.backend.event;

import com.isport.backend.entity.NotificationType;

public record EventUpdateNotificationEvent(
        Long eventId,
        NotificationType type,
        String messagePreview
) {
}