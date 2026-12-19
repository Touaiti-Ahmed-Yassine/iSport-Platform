package com.isport.backend.controller;

import com.isport.backend.dto.message.MessageResponse;
import com.isport.backend.dto.message.SendMessageRequest;
import com.isport.backend.service.MessageService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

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
        @RequestBody SendMessageRequest request,
        Authentication authentication
    ) {
        String userIdentifier = (authentication != null) ? authentication.getName() : null;
        MessageResponse response = messageService.sendMessage(eventId, userIdentifier, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping
    public ResponseEntity<List<MessageResponse>> getMessages(
        @PathVariable Long eventId,
        Authentication authentication
    ) {
        String userIdentifier = (authentication != null) ? authentication.getName() : null;
        List<MessageResponse> messages = messageService.getMessages(eventId, userIdentifier);
        return ResponseEntity.ok(messages);
    }
}