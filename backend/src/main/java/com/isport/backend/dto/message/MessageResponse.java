package com.isport.backend.dto.message;

import com.isport.backend.entity.Message;
import java.time.Instant;

public record MessageResponse(
    Long id,
    Long eventId,
    Long senderId,
    String senderName,
    String content,
    Instant createdAt
) {
    public static MessageResponse fromEntity(Message message) {
        return new MessageResponse(
            message.getId(),
            message.getEvent().getId(),
            message.getSender().getId(),
            message.getSender().getLogin(),
            message.getContent(),
            message.getCreatedAt()
        );
    }
}