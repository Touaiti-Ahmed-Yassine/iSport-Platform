
package com.isport.backend.service;

import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.MessageRepository;
import com.isport.backend.repository.NotificationRepository;
import com.isport.backend.repository.SportRepository;
import com.isport.backend.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.lenient;

@ExtendWith(MockitoExtension.class)
class EventParticipationTest {

    @Mock
    private EventRepository eventRepository;
    @Mock
    private SportRepository sportRepository;
    @Mock
    private UserRepository userRepository;
    @Mock
    private MessageRepository messageRepository;
    @Mock
    private NotificationRepository notificationRepository;
    @Mock
    private ApplicationEventPublisher eventPublisher;

    private EventService service;
    private Event event;

    @BeforeEach
    void setUp() {
        service = new EventService(
                eventRepository,
                sportRepository,
                userRepository,
                messageRepository,
                notificationRepository,
                eventPublisher
        );

        event = new Event();
        event.setTitre("Match test");
        event.setLieu("Stade");
        event.setDate(LocalDate.now().plusDays(2));
        event.setHeure(LocalTime.of(18, 0));
        event.setMaxParticipants(2);
        event.setStatus(EventStatus.OUVERT);

        lenient().when(eventRepository.findByIdForUpdate(1L)).thenReturn(Optional.of(event));
        lenient().when(eventRepository.save(any(Event.class))).thenAnswer(i -> i.getArgument(0));
        mockUser("a@test.com", "alice");
        mockUser("b@test.com", "bob");
        mockUser("c@test.com", "carl");
    }

    private void mockUser(String email, String login) {
        User u = new User();
        u.setEmail(email);
        u.setLogin(login);
        lenient().when(userRepository.findByEmail(email)).thenReturn(Optional.of(u));
    }

    private HttpStatus statusOf(Runnable action) {
        ResponseStatusException ex = assertThrows(ResponseStatusException.class, action::run);
        return HttpStatus.valueOf(ex.getStatusCode().value());
    }

    @Test
    void join_ajouteLeParticipant() {
        Event result = service.joinEvent(1L, "a@test.com");
        assertEquals(1, result.getParticipantsCount());
        assertEquals(EventStatus.OUVERT, result.getStatus());
    }

    @Test
    void join_derniereplace_passeEnComplet() {
        service.joinEvent(1L, "a@test.com");
        Event result = service.joinEvent(1L, "b@test.com");
        assertEquals(2, result.getParticipantsCount());
        assertEquals(EventStatus.COMPLET, result.getStatus());
    }

    @Test
    void join_evenementComplet_refuse() {
        service.joinEvent(1L, "a@test.com");
        service.joinEvent(1L, "b@test.com");
        assertEquals(HttpStatus.CONFLICT, statusOf(() -> service.joinEvent(1L, "c@test.com")));
        assertEquals(2, event.getParticipantsCount());
    }

    @Test
    void join_deuxFois_refuse() {
        service.joinEvent(1L, "a@test.com");
        assertEquals(HttpStatus.CONFLICT, statusOf(() -> service.joinEvent(1L, "a@test.com")));
        assertEquals(1, event.getParticipantsCount());
    }

    @Test
    void join_evenementAnnule_refuse() {
        event.setStatus(EventStatus.ANNULE);
        assertEquals(HttpStatus.CONFLICT, statusOf(() -> service.joinEvent(1L, "a@test.com")));
    }

    @Test
    void join_evenementPasse_refuse() {
        event.setDate(LocalDate.now().minusDays(1));
        assertEquals(HttpStatus.CONFLICT, statusOf(() -> service.joinEvent(1L, "a@test.com")));
    }

    @Test
    void join_sansConnexion_401() {
        assertEquals(HttpStatus.UNAUTHORIZED, statusOf(() -> service.joinEvent(1L, null)));
    }

    @Test
    void join_evenementInconnu_404() {
        assertEquals(HttpStatus.NOT_FOUND, statusOf(() -> service.joinEvent(99L, "a@test.com")));
    }

    @Test
    void leave_retireLeParticipant() {
        service.joinEvent(1L, "a@test.com");
        Event result = service.leaveEvent(1L, "a@test.com");
        assertEquals(0, result.getParticipantsCount());
    }

    @Test
    void leave_placeLiberee_repasseEnOuvert() {
        service.joinEvent(1L, "a@test.com");
        service.joinEvent(1L, "b@test.com");
        assertEquals(EventStatus.COMPLET, event.getStatus());

        Event result = service.leaveEvent(1L, "a@test.com");
        assertEquals(EventStatus.OUVERT, result.getStatus());
        assertEquals(1, result.getParticipantsCount());
    }

    @Test
    void leave_nonInscrit_refuse() {
        assertEquals(HttpStatus.CONFLICT, statusOf(() -> service.leaveEvent(1L, "a@test.com")));
    }

    @Test
    void leave_evenementAnnule_neChangePasLeStatut() {
        service.joinEvent(1L, "a@test.com");
        event.setStatus(EventStatus.ANNULE);
        assertEquals(HttpStatus.CONFLICT, statusOf(() -> service.leaveEvent(1L, "a@test.com")));
        assertEquals(EventStatus.ANNULE, event.getStatus());
    }
}
