package com.isport.backend.controller;

import com.isport.backend.dto.message.MessageResponse;
import com.isport.backend.dto.message.SendMessageRequest;
import com.isport.backend.exception.MessageException;
import com.isport.backend.service.MessageService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/events/{eventId}/messages")
public class MessageController {

    private final MessageService messageService;

    public MessageController(MessageService messageService) {
        this.messageService = messageService;
    }

    @PostMapping
    public ResponseEntity<MessageResponse> sendMessage(
        @PathVariable Long eventId,
        @Valid @RequestBody SendMessageRequest request,
        Authentication authentication
    ) {
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new MessageException(HttpStatus.UNAUTHORIZED, "Authentification requise");
        }

        MessageResponse response = messageService.sendMessage(
            eventId,
            authentication.getName(),
            request
        );
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }
}