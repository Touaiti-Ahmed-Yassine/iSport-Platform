package com.isport.backend.event;

import com.isport.backend.entity.User;

/**
 * Domain event published when a new message is posted in an event chat.
 * ASSUMPTION - confirm with Amine: publish this event from MessageService (US-19/US-20)
 * after persisting the message so US-22 generates notifications cleanly without tight coupling.
 */
public record NewMessageNotificationEvent(
        Long eventId,
        User sender,
        String content
) {
}
