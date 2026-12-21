
package com.isport.backend.service;

import com.isport.backend.dto.notification.NotificationResponse;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.Notification;
import com.isport.backend.entity.NotificationType;
import com.isport.backend.entity.User;
import com.isport.backend.event.EventUpdateNotificationEvent;
import com.isport.backend.event.NewMessageNotificationEvent;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.NotificationRepository;
import com.isport.backend.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class NotificationServiceTest {

    @Mock
    private NotificationRepository notificationRepository;

    @Mock
    private EventRepository eventRepository;

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private NotificationService notificationService;

    private User creator;
    private User participant1;
    private User participant2;
    private Event event;

    @BeforeEach
    void setUp() {
        creator = createUser(1L, "aymen", "aymen@isport.tn");
        participant1 = createUser(2L, "amine", "amine@isport.tn");
        participant2 = createUser(3L, "raslene", "raslene@isport.tn");

        event = new Event();
        event.setId(10L);
        event.setTitre("Match du Samedi");
        event.setCreator(creator);

        Set<User> participants = new LinkedHashSet<>();
        participants.add(participant1);
        participants.add(participant2);
        event.setParticipants(participants);
    }

    private User createUser(Long id, String login, String email) {
        User user = new User();
        ReflectionTestUtils.setField(user, "id", id);
        user.setLogin(login);
        user.setEmail(email);
        return user;
    }

    private Notification createNotification(Long id, User recipient, User sender, String preview, boolean read) {
        Notification notification = new Notification();
        notification.setId(id);
        notification.setRecipient(recipient);
        notification.setSender(sender);
        notification.setEvent(event);
        notification.setType(NotificationType.NEW_MESSAGE);
        notification.setMessagePreview(preview);
        notification.setRead(read);
        notification.setCreatedAt(LocalDateTime.now());
        return notification;
    }

    // --- US-22: Notifications on new messages ---

    @Test
    void notifyNewMessage_WhenSenderIsParticipant_ShouldNotifyCreatorAndOtherParticipantsExcludingSender() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        List<Notification> created = notificationService.notifyNewMessage(10L, participant1, "On commence à 18h !");

        assertEquals(2, created.size());
        List<String> recipientLogins = created.stream()
                .map(n -> n.getRecipient().getLogin())
                .toList();
        assertTrue(recipientLogins.contains("aymen"));
        assertTrue(recipientLogins.contains("raslene"));
        assertFalse(recipientLogins.contains("amine"));

        for (Notification n : created) {
            assertEquals(NotificationType.NEW_MESSAGE, n.getType());
            assertEquals("On commence à 18h !", n.getMessagePreview());
            assertFalse(n.isRead());
            assertEquals(participant1, n.getSender());
            assertEquals(event, n.getEvent());
        }
    }

    @Test
    void notifyNewMessage_WhenSenderIsCreator_ShouldNotifyOnlyParticipants() {
        event.getParticipants().add(creator);
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        List<Notification> created = notificationService.notifyNewMessage(10L, creator, "Bienvenue à tous");

        assertEquals(2, created.size());
        assertTrue(created.stream().noneMatch(n -> n.getRecipient().getId().equals(creator.getId())));
    }

    @Test
    void notifyNewMessage_MultipleMessages_ShouldCreateSeparateNotifications() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        notificationService.notifyNewMessage(10L, participant1, "Premier message");
        notificationService.notifyNewMessage(10L, participant2, "Deuxième message");

        ArgumentCaptor<List<Notification>> captor = ArgumentCaptor.forClass(List.class);
        verify(notificationRepository, times(2)).saveAll(captor.capture());

        List<List<Notification>> batches = captor.getAllValues();
        assertEquals(2, batches.get(0).size());
        assertEquals(2, batches.get(1).size());
        assertEquals("Premier message", batches.get(0).get(0).getMessagePreview());
        assertEquals("Deuxième message", batches.get(1).get(0).getMessagePreview());
    }

    @Test
    void notifyNewMessage_LongMessage_ShouldTruncatePreview() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        String longMsg = "A".repeat(160);
        List<Notification> created = notificationService.notifyNewMessage(10L, participant1, longMsg);

        assertFalse(created.isEmpty());
        String preview = created.get(0).getMessagePreview();
        assertEquals(120, preview.length());
        assertTrue(preview.endsWith("..."));
    }

    @Test
    void notifyNewMessage_BlankMessage_ShouldThrow400() {
        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> notificationService.notifyNewMessage(10L, participant1, "   ")
        );
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatusCode());
        verify(notificationRepository, never()).saveAll(anyList());
    }

    @Test
    void notifyNewMessage_WhenEventMissing_ShouldThrow404() {
        when(eventRepository.findById(999L)).thenReturn(Optional.empty());

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> notificationService.notifyNewMessage(999L, participant1, "Salut")
        );
        assertEquals(HttpStatus.NOT_FOUND, ex.getStatusCode());
    }

    @Test
    void onNewMessage_DomainEvent_ShouldTriggerNotifications() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        notificationService.onNewMessage(new NewMessageNotificationEvent(10L, participant1, "Via event"));

        verify(notificationRepository, times(1)).saveAll(anyList());
    }

    // --- US-23: Notifications on event updates ---

    @Test
    void notifyEventParticipants_WhenEventUpdated_ShouldNotifyParticipantsOnly() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        List<Notification> created = notificationService.notifyEventParticipants(
                10L,
                NotificationType.EVENT_UPDATED,
                "L'événement a été modifié."
        );

        assertEquals(2, created.size());

        for (Notification notification : created) {
            assertEquals(NotificationType.EVENT_UPDATED, notification.getType());
            assertEquals("L'événement a été modifié.", notification.getMessagePreview());
            assertEquals(creator, notification.getSender());
            assertEquals(event, notification.getEvent());
            assertFalse(notification.isRead());
            assertNotEquals(creator, notification.getRecipient());
        }

        List<String> recipients = created.stream()
                .map(notification -> notification.getRecipient().getLogin())
                .toList();

        assertTrue(recipients.contains("amine"));
        assertTrue(recipients.contains("raslene"));
        assertFalse(recipients.contains("aymen"));
        verify(notificationRepository).saveAll(anyList());
    }

    @Test
    void notifyEventParticipants_WhenEventCancelled_ShouldUseCancellationType() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        List<Notification> created = notificationService.notifyEventParticipants(
                10L,
                NotificationType.EVENT_CANCELLED,
                "L'événement a été annulé."
        );

        assertEquals(2, created.size());
        assertTrue(created.stream().allMatch(
                notification -> notification.getType() == NotificationType.EVENT_CANCELLED
        ));
        assertTrue(created.stream().allMatch(
                notification -> notification.getMessagePreview().equals("L'événement a été annulé.")
        ));
    }

    @Test
    void notifyEventParticipants_WhenNoParticipants_ShouldNotSaveNotifications() {
        event.setParticipants(new LinkedHashSet<>());
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));

        List<Notification> created = notificationService.notifyEventParticipants(
                10L,
                NotificationType.EVENT_UPDATED,
                "L'événement a été modifié."
        );

        assertTrue(created.isEmpty());
        verify(notificationRepository, never()).saveAll(anyList());
    }

    @Test
    void onEventUpdated_DomainEvent_ShouldTriggerParticipantNotifications() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        notificationService.onEventUpdated(
                new EventUpdateNotificationEvent(
                        10L,
                        NotificationType.EVENT_UPDATED,
                        "Les détails de l'événement ont changé."
                )
        );

        verify(notificationRepository).saveAll(anyList());
    }

    @Test
    void onEventUpdated_WhenEventCancelled_ShouldTriggerCancellationNotifications() {
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(notificationRepository.saveAll(anyList())).thenAnswer(inv -> inv.getArgument(0));

        notificationService.onEventUpdated(
                new EventUpdateNotificationEvent(
                        10L,
                        NotificationType.EVENT_CANCELLED,
                        "L'événement a été annulé."
                )
        );

        ArgumentCaptor<List<Notification>> captor = ArgumentCaptor.forClass(List.class);
        verify(notificationRepository).saveAll(captor.capture());

        assertTrue(captor.getValue().stream().allMatch(
                notification -> notification.getType() == NotificationType.EVENT_CANCELLED
        ));
    }

    // --- US-24: Counter and read/unread isolation ---

    @Test
    void getUnreadCount_WhenZero_ShouldReturnZero() {
        when(userRepository.findByEmail("aymen@isport.tn")).thenReturn(Optional.of(creator));
        when(notificationRepository.countByRecipientIdAndReadFalse(1L)).thenReturn(0L);

        assertEquals(0L, notificationService.getUnreadCount("aymen@isport.tn"));
    }

    @Test
    void getUnreadCount_WhenMultipleUnread_ShouldReturnExactCount() {
        when(userRepository.findByEmail("aymen@isport.tn")).thenReturn(Optional.of(creator));
        when(notificationRepository.countByRecipientIdAndReadFalse(1L)).thenReturn(4L);

        assertEquals(4L, notificationService.getUnreadCount("aymen@isport.tn"));
    }

    @Test
    void markAsRead_WhenOwner_ShouldPersistReadTrue() {
        Notification unread = createNotification(50L, creator, participant1, "Salut", false);
        when(userRepository.findByEmail("aymen@isport.tn")).thenReturn(Optional.of(creator));
        when(notificationRepository.findById(50L)).thenReturn(Optional.of(unread));
        when(notificationRepository.save(any(Notification.class))).thenAnswer(inv -> inv.getArgument(0));

        NotificationResponse response = notificationService.markAsRead(50L, "aymen@isport.tn");

        assertTrue(response.read());
        verify(notificationRepository).save(unread);
    }

    @Test
    void markAsRead_WhenAnotherUser_ShouldThrow403AndNotSave() {
        Notification otherUsersNotif = createNotification(50L, creator, participant1, "Privé", false);
        when(userRepository.findByEmail("amine@isport.tn")).thenReturn(Optional.of(participant1));
        when(notificationRepository.findById(50L)).thenReturn(Optional.of(otherUsersNotif));

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> notificationService.markAsRead(50L, "amine@isport.tn")
        );

        assertEquals(HttpStatus.FORBIDDEN, ex.getStatusCode());
        assertFalse(otherUsersNotif.isRead());
        verify(notificationRepository, never()).save(any());
    }

    @Test
    void markAsRead_WhenMissing_ShouldThrow404() {
        when(userRepository.findByEmail("aymen@isport.tn")).thenReturn(Optional.of(creator));
        when(notificationRepository.findById(404L)).thenReturn(Optional.empty());

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> notificationService.markAsRead(404L, "aymen@isport.tn")
        );

        assertEquals(HttpStatus.NOT_FOUND, ex.getStatusCode());
    }

    @Test
    void markAllAsRead_ShouldScopeToAuthenticatedUserOnly() {
        when(userRepository.findByEmail("aymen@isport.tn")).thenReturn(Optional.of(creator));
        when(notificationRepository.markAllAsReadByRecipientId(1L)).thenReturn(3);

        int updated = notificationService.markAllAsRead("aymen@isport.tn");

        assertEquals(3, updated);
        verify(notificationRepository).markAllAsReadByRecipientId(1L);
        verify(notificationRepository, never()).markAllAsReadByRecipientId(2L);
    }
}
