package com.isport.backend.integration;

import com.isport.backend.dto.PageResponse;
import com.isport.backend.dto.event.EventSearchCriteria;
import com.isport.backend.dto.event.EventSummaryResponse;
import com.isport.backend.dto.event.EventUpdateRequest;
import com.isport.backend.dto.message.MessageResponse;
import com.isport.backend.dto.message.SendMessageRequest;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;
import com.isport.backend.entity.Notification;
import com.isport.backend.entity.NotificationType;
import com.isport.backend.entity.Sport;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.NotificationRepository;
import com.isport.backend.repository.SportRepository;
import com.isport.backend.repository.UserRepository;
import com.isport.backend.service.EventSearchService;
import com.isport.backend.service.EventService;
import com.isport.backend.service.MessageService;
import com.isport.backend.service.StatisticsService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.Arrays;
import java.util.List;
import java.util.Objects;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest
@Transactional
class PostgreSqlIntegrationTest {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private SportRepository sportRepository;

    @Autowired
    private EventRepository eventRepository;

    @Autowired
    private NotificationRepository notificationRepository;

    @Autowired
    private EventService eventService;

    @Autowired
    private EventSearchService eventSearchService;

    @Autowired
    private MessageService messageService;

    @Autowired
    private StatisticsService statisticsService;

    @Autowired
    private PlatformTransactionManager transactionManager;

    @Test
    void shouldReportOrphanEventsAndSupportTranslateSearch() {
        Long orphanCount = jdbcTemplate.queryForObject(
                "SELECT count(*) FROM events WHERE creator_id IS NULL", Long.class);
        Long totalEvents = jdbcTemplate.queryForObject(
                "SELECT count(*) FROM events", Long.class);

        System.out.println("[PG17 CHECK] total_events=" + totalEvents
                + ", orphan_events(creator_id IS NULL)=" + orphanCount);

        User creator = saveUser("pg_search_creator", "pg_search_creator@test.local");
        Sport sport = sportRepository.findAll().stream().findFirst().orElseThrow();

        Event event = new Event();
        event.setTitre("PG17 Accent Test");
        event.setLieu("Complexe El Ménzah");
        event.setDate(LocalDate.now().plusDays(10));
        event.setHeure(LocalTime.of(19, 0));
        event.setMaxParticipants(10);
        event.setSport(sport);
        event.setStatus(EventStatus.OUVERT);
        event.setCreator(creator);

        Event saved = eventRepository.saveAndFlush(event);

        PageResponse<EventSummaryResponse> result = eventSearchService.search(
                new EventSearchCriteria(
                        sport.getId(),
                        saved.getDate(),
                        saved.getDate(),
                        "menzah"
                ),
                0,
                20
        );

        assertTrue(
                result.content().stream().anyMatch(e -> e.id().equals(saved.getId())),
                "PostgreSQL translate() search should match accented lieu 'Complexe El Ménzah'"
        );

        assertEquals(
                2,
                EventSummaryResponse.CreatorSummary.class.getRecordComponents().length
        );
    }

    @Test
    void shouldTriggerNotificationOnMessageAndRejectHardDeleteWith409() {
        User creator = saveUser("pg_chat_creator", "pg_chat_creator@test.local");
        User participant = saveUser("pg_chat_participant", "pg_chat_participant@test.local");
        Sport sport = sportRepository.findAll().stream().findFirst().orElseThrow();

        Event event = createEvent(
                "PG17 Chat & Delete Guard",
                "Stade de Radès",
                creator,
                sport
        );

        Event saved = eventRepository.saveAndFlush(event);

        eventService.joinEvent(saved.getId(), participant.getEmail());

        MessageResponse msg = messageService.sendMessage(
                saved.getId(),
                participant.getEmail(),
                new SendMessageRequest("Bonjour depuis le test PG17")
        );

        assertEquals(participant.getLogin(), msg.senderName());
        assertEquals(1L, notificationRepository.countByRecipientIdAndReadFalse(creator.getId()));
        assertEquals(0L, notificationRepository.countByRecipientIdAndReadFalse(participant.getId()));

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> eventService.deleteEvent(saved.getId(), creator.getEmail())
        );

        assertEquals(HttpStatus.CONFLICT, ex.getStatusCode());

        Event cancelled = eventService.cancelEvent(saved.getId(), creator.getEmail());
        assertEquals(EventStatus.ANNULE, cancelled.getStatus());
    }

    /**
     * This test deliberately runs without the class-level test transaction.
     * EventService must commit before the AFTER_COMMIT notification listener runs.
     */
    @Test
    @Transactional(propagation = Propagation.NOT_SUPPORTED)
    void shouldTriggerAfterCommitEventUpdateNotificationsForParticipants() {
        User creator = null;
        User participant = null;
        User unrelatedUser = null;
        Long eventId = null;

        try {
            creator = saveUser("pg_update_creator", "pg_update_creator@test.local");
            participant = saveUser("pg_update_participant", "pg_update_participant@test.local");
            unrelatedUser = saveUser("pg_update_unrelated", "pg_update_unrelated@test.local");

            Sport sport = sportRepository.findAll().stream().findFirst().orElseThrow();

            Event event = createEvent(
                    "PG17 Event Before Update",
                    "Tunis",
                    creator,
                    sport
            );

            Event saved = eventRepository.saveAndFlush(event);
            eventId = saved.getId();

            eventService.joinEvent(eventId, participant.getEmail());

            EventUpdateRequest request = new EventUpdateRequest();
            request.setTitre("PG17 Event After Update");

            Event updated = eventService.updateEvent(
                    eventId,
                    request,
                    creator.getEmail()
            );

            assertEquals("PG17 Event After Update", updated.getTitre());

            List<Notification> participantNotifications =
                    notificationRepository.findByRecipientIdOrderByCreatedAtDesc(
                            participant.getId()
                    );

            assertEquals(
                    1,
                    participantNotifications.size(),
                    "The participant should receive exactly one notification after commit"
            );

            Notification notification = participantNotifications.get(0);

            assertEquals(NotificationType.EVENT_UPDATED, notification.getType());
            assertEquals(participant.getId(), notification.getRecipient().getId());
            assertEquals(creator.getId(), notification.getSender().getId());
            assertEquals(eventId, notification.getEvent().getId());
            assertEquals("Événement modifié : titre.", notification.getMessagePreview());
            assertFalse(notification.isRead());

            assertEquals(
                    0L,
                    notificationRepository.countByRecipientIdAndReadFalse(creator.getId()),
                    "The creator must not receive their own update notification"
            );

            assertEquals(
                    0L,
                    notificationRepository.countByRecipientIdAndReadFalse(unrelatedUser.getId()),
                    "An unrelated user must not receive the notification"
            );

            assertTrue(notificationRepository.existsByEventId(eventId));
        } finally {
            cleanupCommittedTestData(
                    eventId,
                    creator != null ? creator.getId() : null,
                    participant != null ? participant.getId() : null,
                    unrelatedUser != null ? unrelatedUser.getId() : null
            );
        }
    }

    /**
     * This test also runs without the class-level test transaction.
     * It verifies the AFTER_COMMIT listener and duplicate-cancellation protection.
     */
    @Test
    @Transactional(propagation = Propagation.NOT_SUPPORTED)
    void shouldTriggerAfterCommitCancellationNotificationsWithoutDuplicates() {
        User creator = null;
        User participant = null;
        User unrelatedUser = null;
        Long eventId = null;

        try {
            creator = saveUser("pg_cancel_creator", "pg_cancel_creator@test.local");
            participant = saveUser("pg_cancel_participant", "pg_cancel_participant@test.local");
            unrelatedUser = saveUser("pg_cancel_unrelated", "pg_cancel_unrelated@test.local");

            Sport sport = sportRepository.findAll().stream().findFirst().orElseThrow();

            Event event = createEvent(
                    "PG17 Event Cancellation",
                    "Sousse",
                    creator,
                    sport
            );

            Event saved = eventRepository.saveAndFlush(event);
            eventId = saved.getId();

            eventService.joinEvent(eventId, participant.getEmail());

            Event cancelled = eventService.cancelEvent(eventId, creator.getEmail());

            assertEquals(EventStatus.ANNULE, cancelled.getStatus());

            // A second cancellation must not publish another notification.
            Event cancelledAgain = eventService.cancelEvent(eventId, creator.getEmail());

            assertEquals(EventStatus.ANNULE, cancelledAgain.getStatus());

            List<Notification> participantNotifications =
                    notificationRepository.findByRecipientIdOrderByCreatedAtDesc(
                            participant.getId()
                    );

            assertEquals(
                    1,
                    participantNotifications.size(),
                    "Repeated cancellation must not create duplicate notifications"
            );

            Notification notification = participantNotifications.get(0);

            assertEquals(NotificationType.EVENT_CANCELLED, notification.getType());
            assertEquals(participant.getId(), notification.getRecipient().getId());
            assertEquals(creator.getId(), notification.getSender().getId());
            assertEquals(eventId, notification.getEvent().getId());
            assertEquals("Cet événement a été annulé.", notification.getMessagePreview());
            assertFalse(notification.isRead());

            assertEquals(
                    0L,
                    notificationRepository.countByRecipientIdAndReadFalse(creator.getId()),
                    "The creator must not receive their own cancellation notification"
            );

            assertEquals(
                    0L,
                    notificationRepository.countByRecipientIdAndReadFalse(unrelatedUser.getId()),
                    "An unrelated user must not receive the notification"
            );
        } finally {
            cleanupCommittedTestData(
                    eventId,
                    creator != null ? creator.getId() : null,
                    participant != null ? participant.getId() : null,
                    unrelatedUser != null ? unrelatedUser.getId() : null
            );
        }
    }

    // US-28: personal statistics integration tests

    @Test
    void shouldCalculatePersonalStatisticsAndIsolateUsers() {
        User statsUser = saveUser("pg_stats_user", "pg_stats_user@test.local");
        User otherUser = saveUser("pg_stats_other", "pg_stats_other@test.local");
        Sport sport = sportRepository.findAll().stream().findFirst().orElseThrow();

        // One event created by the authenticated user.
        eventRepository.saveAndFlush(
                createEvent("Stats Created Event", "Tunis", statsUser, sport)
        );

        // One upcoming open event joined by the authenticated user.
        Event upcomingOpen = createEvent(
                "Stats Upcoming Open",
                "Tunis",
                otherUser,
                sport
        );
        upcomingOpen.addParticipant(statsUser);
        eventRepository.saveAndFlush(upcomingOpen);

        // One upcoming full event joined by the authenticated user.
        Event upcomingFull = createEvent(
                "Stats Upcoming Full",
                "Tunis",
                otherUser,
                sport
        );
        upcomingFull.setStatus(EventStatus.COMPLET);
        upcomingFull.addParticipant(statsUser);
        eventRepository.saveAndFlush(upcomingFull);

        // One completed event joined by the authenticated user.
        Event completed = createEvent(
                "Stats Completed",
                "Tunis",
                otherUser,
                sport
        );
        completed.setDate(LocalDate.now().minusDays(2));
        completed.setStatus(EventStatus.TERMINE);
        completed.addParticipant(statsUser);
        eventRepository.saveAndFlush(completed);

        // A cancelled event is joined, but must not count as upcoming.
        Event cancelled = createEvent(
                "Stats Cancelled",
                "Tunis",
                otherUser,
                sport
        );
        cancelled.setStatus(EventStatus.ANNULE);
        cancelled.addParticipant(statsUser);
        eventRepository.saveAndFlush(cancelled);

        // An event belonging only to another user must not affect the stats.
        Event otherUsersEvent = createEvent(
                "Other User Event",
                "Sousse",
                otherUser,
                sport
        );
        otherUsersEvent.addParticipant(otherUser);
        eventRepository.saveAndFlush(otherUsersEvent);

        var result = statisticsService.getMyStats(statsUser.getEmail());

        assertEquals(1L, result.eventsCreated());
        assertEquals(4L, result.eventsJoined());
        assertEquals(2L, result.upcomingEvents());
        assertEquals(1L, result.completedEvents());
    }

    @Test
    void shouldReturnZeroStatisticsForUserWithoutActivity() {
        User inactiveUser = saveUser(
                "pg_stats_inactive",
                "pg_stats_inactive@test.local"
        );

        var result = statisticsService.getMyStats(inactiveUser.getEmail());

        assertEquals(0L, result.eventsCreated());
        assertEquals(0L, result.eventsJoined());
        assertEquals(0L, result.upcomingEvents());
        assertEquals(0L, result.completedEvents());
    }

    /**
     * The committed AFTER_COMMIT tests create committed data, so their cleanup
     * must execute in its own transaction.
     */
    private void cleanupCommittedTestData(Long eventId, Long... userIds) {
        new TransactionTemplate(transactionManager).executeWithoutResult(status -> {
            if (eventId != null) {
                List<Long> notificationIds = notificationRepository.findAll()
                        .stream()
                        .filter(notification ->
                                notification.getEvent() != null
                                        && eventId.equals(notification.getEvent().getId()))
                        .map(Notification::getId)
                        .filter(Objects::nonNull)
                        .toList();

                if (!notificationIds.isEmpty()) {
                    notificationRepository.deleteAllById(notificationIds);
                    notificationRepository.flush();
                }

                if (eventRepository.existsById(eventId)) {
                    eventRepository.deleteById(eventId);
                    eventRepository.flush();
                }
            }

            List<Long> existingUserIds = Arrays.stream(userIds)
                    .filter(Objects::nonNull)
                    .toList();

            if (!existingUserIds.isEmpty()) {
                userRepository.deleteAllById(existingUserIds);
                userRepository.flush();
            }
        });
    }

    private Event createEvent(String title, String location, User creator, Sport sport) {
        Event event = new Event();
        event.setTitre(title);
        event.setLieu(location);
        event.setDate(LocalDate.now().plusDays(12));
        event.setHeure(LocalTime.of(18, 0));
        event.setMaxParticipants(8);
        event.setSport(sport);
        event.setStatus(EventStatus.OUVERT);
        event.setCreator(creator);
        return event;
    }

    private User saveUser(String login, String email) {
        User user = new User();
        user.setLogin(login);
        user.setEmail(email);
        user.setPassword("$2a$10$dummyHashedPasswordForRollbackTestOnly1234567890123456");
        return userRepository.saveAndFlush(user);
    }
}