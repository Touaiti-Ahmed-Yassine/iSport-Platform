package com.isport.backend.service;

import com.isport.backend.dto.message.MessageResponse;
import com.isport.backend.dto.message.SendMessageRequest;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.Message;
import com.isport.backend.entity.User;
import com.isport.backend.event.NewMessageNotificationEvent;
import com.isport.backend.exception.MessageException;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.MessageRepository;
import com.isport.backend.repository.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.List;

@Service
public class MessageService {

    private static final Logger log = LoggerFactory.getLogger(MessageService.class);
    private static final int MAX_CONTENT_LENGTH = 1000;

    private final MessageRepository messageRepository;
    private final EventRepository eventRepository;
    private final UserRepository userRepository;
    private final SimpMessagingTemplate messagingTemplate;
    private final ApplicationEventPublisher eventPublisher;

    public MessageService(
        MessageRepository messageRepository,
        EventRepository eventRepository,
        UserRepository userRepository,
        SimpMessagingTemplate messagingTemplate,
        ApplicationEventPublisher eventPublisher
    ) {
        this.messageRepository = messageRepository;
        this.eventRepository = eventRepository;
        this.userRepository = userRepository;
        this.messagingTemplate = messagingTemplate;
        this.eventPublisher = eventPublisher;
    }

    @Transactional
    public MessageResponse sendMessage(Long eventId, String userIdentifier, SendMessageRequest request) {
        if (userIdentifier == null || userIdentifier.isBlank()) {
            throw new MessageException(HttpStatus.UNAUTHORIZED, "Authentification requise");
        }

        String cleanedContent = (request != null && request.content() != null)
            ? request.content().trim()
            : "";

        if (cleanedContent.isEmpty()) {
            throw new MessageException(HttpStatus.BAD_REQUEST, "Le message ne peut pas être vide");
        }
        if (cleanedContent.length() > MAX_CONTENT_LENGTH) {
            throw new MessageException(
                HttpStatus.BAD_REQUEST,
                "Le message ne doit pas dépasser " + MAX_CONTENT_LENGTH + " caractères"
            );
        }

        User sender = userRepository.findByEmail(userIdentifier)
            .orElseThrow(() -> new MessageException(HttpStatus.UNAUTHORIZED, "Utilisateur introuvable"));

        Event event = eventRepository.findById(eventId)
            .orElseThrow(() -> new MessageException(HttpStatus.NOT_FOUND, "Événement introuvable"));

        if (!isAuthorizedToChat(event, sender)) {
            throw new MessageException(
                HttpStatus.FORBIDDEN,
                "Vous devez être créateur ou participant de cet événement pour envoyer un message"
            );
        }

        Message message = new Message(cleanedContent, event, sender);
        Message saved = messageRepository.save(message);
        MessageResponse response = MessageResponse.fromEntity(saved);

        eventPublisher.publishEvent(new NewMessageNotificationEvent(eventId, sender, cleanedContent));
        broadcastAfterCommit(eventId, response);

        return response;
    }

    @Transactional(readOnly = true)
    public List<MessageResponse> getMessages(Long eventId, String userIdentifier) {
        if (userIdentifier == null || userIdentifier.isBlank()) {
            throw new MessageException(HttpStatus.UNAUTHORIZED, "Authentification requise");
        }

        User user = userRepository.findByEmail(userIdentifier)
            .orElseThrow(() -> new MessageException(HttpStatus.UNAUTHORIZED, "Utilisateur introuvable"));

        Event event = eventRepository.findById(eventId)
            .orElseThrow(() -> new MessageException(HttpStatus.NOT_FOUND, "Événement introuvable"));

        if (!isAuthorizedToChat(event, user)) {
            throw new MessageException(
                HttpStatus.FORBIDDEN,
                "Vous devez être créateur ou participant de cet événement pour consulter les messages"
            );
        }

        return messageRepository.findByEventIdOrderByCreatedAtAsc(eventId)
            .stream()
            .map(MessageResponse::fromEntity)
            .toList();
    }

    private void broadcastAfterCommit(Long eventId, MessageResponse response) {
        String destination = "/topic/events/" + eventId + "/messages";
        Runnable publishTask = () -> {
            try {
                messagingTemplate.convertAndSend(destination, response);
            } catch (RuntimeException ex) {
                log.warn("Échec de la diffusion WebSocket sur {} : {}", destination, ex.getMessage());
            }
        };

        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    publishTask.run();
                }
            });
        } else {
            publishTask.run();
        }
    }

    private boolean isAuthorizedToChat(Event event, User user) {
        boolean isCreator = event.getCreator() != null
            && user.getId() != null
            && user.getId().equals(event.getCreator().getId());

        return isCreator || event.hasParticipant(user);
    }
}