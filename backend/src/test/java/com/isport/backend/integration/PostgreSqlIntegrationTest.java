package com.isport.backend.integration;

import com.isport.backend.dto.PageResponse;
import com.isport.backend.dto.event.EventSearchCriteria;
import com.isport.backend.dto.event.EventSummaryResponse;
import com.isport.backend.dto.message.MessageResponse;
import com.isport.backend.dto.message.SendMessageRequest;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;
import com.isport.backend.entity.Sport;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.NotificationRepository;
import com.isport.backend.repository.SportRepository;
import com.isport.backend.repository.UserRepository;
import com.isport.backend.service.EventSearchService;
import com.isport.backend.service.EventService;
import com.isport.backend.service.MessageService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalTime;

import static org.junit.jupiter.api.Assertions.*;

/**
 * PostgreSQL 17 integration checks (rolled back automatically via @Transactional).
 * Verifies translate() accent-insensitive search, NewMessageNotificationEvent wiring,
 * participant chat authorization, orphan event count inspection, and 409 hard-delete guard.
 */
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

    @Test
    void shouldReportOrphanEventsAndSupportTranslateSearch() {
        Long orphanCount = jdbcTemplate.queryForObject(
                "SELECT count(*) FROM events WHERE creator_id IS NULL", Long.class);
        Long totalEvents = jdbcTemplate.queryForObject(
                "SELECT count(*) FROM events", Long.class);
        System.out.println("[PG17 CHECK] total_events=" + totalEvents + ", orphan_events(creator_id IS NULL)=" + orphanCount);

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

        // Search without accents ("menzah") must match "Complexe El Ménzah" via PostgreSQL translate()
        PageResponse<EventSummaryResponse> result = eventSearchService.search(
                new EventSearchCriteria(sport.getId(), saved.getDate(), saved.getDate(), "menzah"),
                0,
                20
        );

        assertTrue(result.content().stream().anyMatch(e -> e.id().equals(saved.getId())),
                "PostgreSQL translate() search should match accented lieu 'Complexe El Ménzah' for query 'menzah'");
        // Verify creator email is not exposed in EventSummaryResponse
        assertEquals(2, EventSummaryResponse.CreatorSummary.class.getRecordComponents().length);
    }

    @Test
    void shouldTriggerNotificationOnMessageAndRejectHardDeleteWith409() {
        User creator = saveUser("pg_chat_creator", "pg_chat_creator@test.local");
        User participant = saveUser("pg_chat_participant", "pg_chat_participant@test.local");
        Sport sport = sportRepository.findAll().stream().findFirst().orElseThrow();

        Event event = new Event();
        event.setTitre("PG17 Chat & Delete Guard");
        event.setLieu("Stade de Radès");
        event.setDate(LocalDate.now().plusDays(12));
        event.setHeure(LocalTime.of(18, 0));
        event.setMaxParticipants(8);
        event.setSport(sport);
        event.setStatus(EventStatus.OUVERT);
        event.setCreator(creator);
        Event saved = eventRepository.saveAndFlush(event);

        // Participant joins event
        eventService.joinEvent(saved.getId(), participant.getEmail());

        // Participant sends message -> publishes NewMessageNotificationEvent -> notifies creator only
        MessageResponse msg = messageService.sendMessage(
                saved.getId(),
                participant.getEmail(),
                new SendMessageRequest("Bonjour depuis le test PG17")
        );
        assertEquals(participant.getLogin(), msg.senderName());
        assertEquals(1L, notificationRepository.countByRecipientIdAndReadFalse(creator.getId()));
        assertEquals(0L, notificationRepository.countByRecipientIdAndReadFalse(participant.getId()));

        // Hard delete must fail with HTTP 409 Conflict because dependent messages/notifications exist
        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> eventService.deleteEvent(saved.getId(), creator.getEmail())
        );
        assertEquals(HttpStatus.CONFLICT, ex.getStatusCode());

        // Soft cancel must still succeed
        Event cancelled = eventService.cancelEvent(saved.getId(), creator.getEmail());
        assertEquals(EventStatus.ANNULE, cancelled.getStatus());
    }

    private User saveUser(String login, String email) {
        User user = new User();
        user.setLogin(login);
        user.setEmail(email);
        user.setPassword("$2a$10$dummyHashedPasswordForRollbackTestOnly1234567890123456");
        return userRepository.saveAndFlush(user);
    }
}
