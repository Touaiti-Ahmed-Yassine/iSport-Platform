package com.isport.backend.service;

import com.isport.backend.dto.notification.NotificationResponse;
import com.isport.backend.dto.notification.UnreadCountResponse;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.Notification;
import com.isport.backend.entity.NotificationType;
import com.isport.backend.entity.User;
import com.isport.backend.event.NewMessageNotificationEvent;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.NotificationRepository;
import com.isport.backend.repository.UserRepository;
import org.springframework.context.event.EventListener;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Business logic for event message notifications (US-22) and unread counter/read status (US-24).
 *
 * ASSUMPTION - confirm with Amine (US-19/20/21) and US-23 owner:
 * - Recipients for a new event message are the event creator and all registered participants,
 *   deduplicated and excluding the sender.
 * - Message preview is truncated to 120 characters.
 * - Delivery uses the existing REST API style (no WebSocket/SSE dependency exists in the repo).
 */
@Service
public class NotificationService {

    private static final int PREVIEW_MAX_LENGTH = 120;

    private final NotificationRepository notificationRepository;
    private final EventRepository eventRepository;
    private final UserRepository userRepository;

    public NotificationService(NotificationRepository notificationRepository,
                               EventRepository eventRepository,
                               UserRepository userRepository) {
        this.notificationRepository = notificationRepository;
        this.eventRepository = eventRepository;
        this.userRepository = userRepository;
    }

    /**
     * Hook for Amine's messaging service via Spring ApplicationEventPublisher.
     */
    @EventListener
    @Transactional
    public void onNewMessage(NewMessageNotificationEvent domainEvent) {
        if (domainEvent == null) {
            return;
        }
        notifyNewMessage(domainEvent.eventId(), domainEvent.sender(), domainEvent.content());
    }

    /**
     * US-22: Create persistent notifications for concerned users of an event when a message is published.
     * Excludes the sender from receiving their own message notification.
     */
    @Transactional
    public List<Notification> notifyNewMessage(Long eventId, User sender, String messageContent) {
        if (eventId == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "L'identifiant de l'événement est obligatoire.");
        }
        if (sender == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "L'expéditeur du message est obligatoire.");
        }
        if (messageContent == null || messageContent.isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Le contenu du message est obligatoire.");
        }

        Event event = eventRepository.findById(eventId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Événement introuvable."));

        Map<String, User> recipientsByKey = new LinkedHashMap<>();
        if (event.getCreator() != null) {
            recipientsByKey.put(userKey(event.getCreator()), event.getCreator());
        }
        if (event.getParticipants() != null) {
            for (User participant : event.getParticipants()) {
                if (participant != null) {
                    recipientsByKey.putIfAbsent(userKey(participant), participant);
                }
            }
        }

        // Exclude sender
        String senderKey = userKey(sender);
        recipientsByKey.remove(senderKey);

        if (recipientsByKey.isEmpty()) {
            return List.of();
        }

        String preview = buildPreview(messageContent);
        LocalDateTime now = LocalDateTime.now();

        List<Notification> toSave = new ArrayList<>();
        for (User recipient : recipientsByKey.values()) {
            Notification notification = new Notification();
            notification.setRecipient(recipient);
            notification.setSender(sender);
            notification.setEvent(event);
            notification.setType(NotificationType.NEW_MESSAGE);
            notification.setMessagePreview(preview);
            notification.setRead(false);
            notification.setCreatedAt(now);
            toSave.add(notification);
        }

        return notificationRepository.saveAll(toSave);
    }

    /**
     * US-22: List all notifications belonging to the currently authenticated user (newest first).
     */
    @Transactional(readOnly = true)
    public List<NotificationResponse> getMyNotifications() {
        return getUserNotifications(getCurrentUsername());
    }

    @Transactional(readOnly = true)
    public List<NotificationResponse> getUserNotifications(String username) {
        User currentUser = requireUser(username);
        return notificationRepository.findByRecipientIdOrderByCreatedAtDesc(currentUser.getId())
                .stream()
                .map(NotificationResponse::from)
                .toList();
    }

    /**
     * US-24: Retrieve unread notification counter for the currently authenticated user.
     */
    @Transactional(readOnly = true)
    public UnreadCountResponse getMyUnreadCount() {
        return new UnreadCountResponse(getUnreadCount(getCurrentUsername()));
    }

    @Transactional(readOnly = true)
    public long getUnreadCount(String username) {
        User currentUser = requireUser(username);
        return notificationRepository.countByRecipientIdAndReadFalse(currentUser.getId());
    }

    /**
     * US-24: Mark a single notification as read, enforcing strict recipient ownership in the backend.
     */
    @Transactional
    public NotificationResponse markAsRead(Long notificationId) {
        return markAsRead(notificationId, getCurrentUsername());
    }

    @Transactional
    public NotificationResponse markAsRead(Long notificationId, String username) {
        User currentUser = requireUser(username);
        Notification notification = notificationRepository.findById(notificationId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Notification introuvable."));

        if (notification.getRecipient() == null || !isSameUser(notification.getRecipient(), currentUser)) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Vous ne pouvez pas modifier la notification d'un autre utilisateur."
            );
        }

        if (!notification.isRead()) {
            notification.setRead(true);
            notification = notificationRepository.save(notification);
        }

        return NotificationResponse.from(notification);
    }

    /**
     * US-24: Mark all unread notifications for the authenticated user as read.
     */
    @Transactional
    public int markAllAsRead() {
        return markAllAsRead(getCurrentUsername());
    }

    @Transactional
    public int markAllAsRead(String username) {
        User currentUser = requireUser(username);
        return notificationRepository.markAllAsReadByRecipientId(currentUser.getId());
    }

    private User requireUser(String username) {
        if (username == null || username.isBlank()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Authentification requise.");
        }
        return userRepository.findByEmail(username)
                .or(() -> userRepository.findByLogin(username))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Utilisateur introuvable."));
    }

    private String getCurrentUsername() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Authentification requise.");
        }
        return authentication.getName();
    }

    private boolean isSameUser(User a, User b) {
        if (a.getId() != null && b.getId() != null) {
            return a.getId().equals(b.getId());
        }
        return userKey(a).equals(userKey(b));
    }

    private String userKey(User user) {
        if (user.getId() != null) {
            return "id:" + user.getId();
        }
        if (user.getEmail() != null && !user.getEmail().isBlank()) {
            return "email:" + user.getEmail().trim().toLowerCase();
        }
        return "login:" + (user.getLogin() != null ? user.getLogin().trim().toLowerCase() : "");
    }

    private String buildPreview(String content) {
        String trimmed = content.trim().replaceAll("\\s+", " ");
        if (trimmed.length() <= PREVIEW_MAX_LENGTH) {
            return trimmed;
        }
        return trimmed.substring(0, PREVIEW_MAX_LENGTH - 3) + "...";
    }
}
