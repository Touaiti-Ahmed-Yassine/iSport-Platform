
package com.isport.backend.service;

import com.isport.backend.dto.event.EventUpdateRequest;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;
import com.isport.backend.entity.NotificationType;
import com.isport.backend.entity.Sport;
import com.isport.backend.entity.User;
import com.isport.backend.event.EventUpdateNotificationEvent;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.MessageRepository;
import com.isport.backend.repository.NotificationRepository;
import com.isport.backend.repository.SportRepository;
import com.isport.backend.repository.UserRepository;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;

@Service
public class EventService {

    private final EventRepository eventRepository;
    private final SportRepository sportRepository;
    private final UserRepository userRepository;
    private final MessageRepository messageRepository;
    private final NotificationRepository notificationRepository;
    private final ApplicationEventPublisher eventPublisher;

    public EventService(EventRepository eventRepository,
                        SportRepository sportRepository,
                        UserRepository userRepository,
                        MessageRepository messageRepository,
                        NotificationRepository notificationRepository,
                        ApplicationEventPublisher eventPublisher) {
        this.eventRepository = eventRepository;
        this.sportRepository = sportRepository;
        this.userRepository = userRepository;
        this.messageRepository = messageRepository;
        this.notificationRepository = notificationRepository;
        this.eventPublisher = eventPublisher;
    }

    public Event createEvent(Event event) {
        return createEvent(event, getCurrentUsername());
    }

    public Event createEvent(Event event, String currentUsername) {
        User creator = requireUser(currentUsername);
        if (event.getTitre() == null || event.getTitre().isBlank()) {
            throw badRequest("Le titre est obligatoire");
        }
        if (event.getLieu() == null || event.getLieu().isBlank()) {
            throw badRequest("Le lieu est obligatoire");
        }
        if (event.getDate() == null || event.getHeure() == null) {
            throw badRequest("La date et l'heure sont obligatoires");
        }
        if (!LocalDateTime.of(event.getDate(), event.getHeure()).isAfter(LocalDateTime.now())) {
            throw badRequest("La date et l'heure doivent être dans le futur");
        }
        if (event.getMaxParticipants() < 1) {
            throw badRequest("Le nombre maximum de participants doit être au moins 1");
        }
        if (event.getDureeMinutes() != null && event.getDureeMinutes() < 1) {
            throw badRequest("La durée doit être positive");
        }
        if (event.getSport() == null || event.getSport().getId() == null) {
            throw badRequest("Le sport est obligatoire");
        }

        Sport sport = sportRepository.findById(event.getSport().getId())
                .orElseThrow(() -> badRequest("Sport introuvable"));
        event.setId(null);
        event.setSport(sport);
        // Never trust a creator supplied by the client payload.
        event.setCreator(creator);

        if (event.getStatus() == null) {
            event.setStatus(EventStatus.OUVERT);
        }

        return eventRepository.save(event);
    }

    /**
     * US-07: Détails d'un événement
     */
    public Event getEventById(Long id) {
        return eventRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Événement introuvable avec l'id : " + id
                ));
    }

    /**
     * US-09 / US-23: Modification d'événements et notification des participants.
     */
    @Transactional
    public Event updateEvent(Long id, EventUpdateRequest request) {
        return updateEvent(id, request, getCurrentUsername());
    }

    @Transactional
    public Event updateEvent(Long id, EventUpdateRequest request, String currentUsername) {
        Event event = getEventById(id);
        verifyCreator(event, currentUsername);

        EventStatus previousStatus = event.getStatus();
        List<String> changes = new ArrayList<>();

        if (request.getTitre() != null) {
            if (request.getTitre().isBlank()) {
                throw badRequest("Le titre ne peut pas être vide");
            }
            if (!Objects.equals(event.getTitre(), request.getTitre())) {
                changes.add("titre");
            }
            event.setTitre(request.getTitre());
        }

        if (request.getDescription() != null) {
            if (!Objects.equals(event.getDescription(), request.getDescription())) {
                changes.add("description");
            }
            event.setDescription(request.getDescription());
        }

        if (request.getLieu() != null) {
            if (request.getLieu().isBlank()) {
                throw badRequest("Le lieu ne peut pas être vide");
            }
            if (!Objects.equals(event.getLieu(), request.getLieu())) {
                changes.add("lieu");
            }
            event.setLieu(request.getLieu());
        }

        if (request.getLatitude() != null) {
            if (!Objects.equals(event.getLatitude(), request.getLatitude())) {
                changes.add("position");
            }
            event.setLatitude(request.getLatitude());
        }

        if (request.getLongitude() != null) {
            if (!Objects.equals(event.getLongitude(), request.getLongitude())
                    && !changes.contains("position")) {
                changes.add("position");
            }
            event.setLongitude(request.getLongitude());
        }

        if (request.getSportId() != null) {
            Sport sport = sportRepository.findById(request.getSportId())
                    .orElseThrow(() -> badRequest("Sport introuvable"));

            if (event.getSport() == null
                    || !Objects.equals(event.getSport().getId(), sport.getId())) {
                changes.add("sport");
            }
            event.setSport(sport);
        }

        LocalDate newDate = request.getDate() != null
                ? request.getDate() : event.getDate();
        LocalTime newHeure = request.getHeure() != null
                ? request.getHeure() : event.getHeure();

        if (request.getDate() != null || request.getHeure() != null) {
            if (!LocalDateTime.of(newDate, newHeure).isAfter(LocalDateTime.now())) {
                throw badRequest("La date et l'heure doivent être dans le futur");
            }

            if (!Objects.equals(event.getDate(), newDate)) {
                changes.add("date");
            }
            if (!Objects.equals(event.getHeure(), newHeure)) {
                changes.add("heure");
            }

            event.setDate(newDate);
            event.setHeure(newHeure);
        }

        if (request.getDureeMinutes() != null) {
            if (request.getDureeMinutes() < 1) {
                throw badRequest("La durée doit être positive");
            }
            if (!Objects.equals(event.getDureeMinutes(), request.getDureeMinutes())) {
                changes.add("durée");
            }
            event.setDureeMinutes(request.getDureeMinutes());
        }

        if (request.getMaxParticipants() != null) {
            if (request.getMaxParticipants() < 1) {
                throw badRequest("Le nombre maximum de participants doit être au moins 1");
            }
            if (request.getMaxParticipants() < event.getParticipants().size()) {
                throw badRequest("Le maximum ne peut pas être inférieur au nombre d'inscrits ("
                        + event.getParticipants().size() + ")");
            }
            if (!Objects.equals(event.getMaxParticipants(), request.getMaxParticipants())) {
                changes.add("nombre maximum de participants");
            }
            event.setMaxParticipants(request.getMaxParticipants());
        }

        if (request.getStatus() != null && !request.getStatus().isBlank()) {
            try {
                event.setStatus(EventStatus.valueOf(request.getStatus().toUpperCase()));
            } catch (IllegalArgumentException e) {
                throw badRequest("Statut invalide : " + request.getStatus());
            }
        }

        // US-13: Le statut suit le nombre de places si aucun statut n'est imposé.
        if (request.getStatus() == null || request.getStatus().isBlank()) {
            refreshStatus(event);
        }

        if (previousStatus != event.getStatus() && !changes.contains("statut")) {
            changes.add("statut");
        }

        Event savedEvent = eventRepository.save(event);

        // US-23: No notification for an unchanged event.
        if (!changes.isEmpty()) {
            NotificationType type =
                    event.getStatus() == EventStatus.ANNULE
                            && previousStatus != EventStatus.ANNULE
                            ? NotificationType.EVENT_CANCELLED
                            : NotificationType.EVENT_UPDATED;

            String preview = type == NotificationType.EVENT_CANCELLED
                    ? "Cet événement a été annulé."
                    : "Événement modifié : " + String.join(", ", changes) + ".";

            eventPublisher.publishEvent(
                    new EventUpdateNotificationEvent(event.getId(), type, preview)
            );
        }

        return savedEvent;
    }

    /**
     * US-11: Rejoindre un événement
     */
    @Transactional
    public Event joinEvent(Long id) {
        return joinEvent(id, getCurrentUsername());
    }

    @Transactional
    public Event joinEvent(Long id, String currentUsername) {
        User user = requireUser(currentUsername);
        Event event = getEventForUpdate(id);
        ensureJoinable(event);

        if (event.hasParticipant(user)) {
            throw conflict("Vous participez déjà à cet événement");
        }
        if (event.isFull()) {
            throw conflict("Cet événement est complet");
        }

        event.addParticipant(user);
        refreshStatus(event);
        return eventRepository.save(event);
    }

    /**
     * US-12: Quitter un événement
     */
    @Transactional
    public Event leaveEvent(Long id) {
        return leaveEvent(id, getCurrentUsername());
    }

    @Transactional
    public Event leaveEvent(Long id, String currentUsername) {
        User user = requireUser(currentUsername);
        Event event = getEventForUpdate(id);
        ensureJoinable(event);

        if (!event.hasParticipant(user)) {
            throw conflict("Vous ne participez pas à cet événement");
        }

        event.removeParticipant(user);
        refreshStatus(event);
        return eventRepository.save(event);
    }

    /**
     * US-13: COMPLET quand toutes les places sont prises, OUVERT quand une place se libère.
     * Les statuts ANNULE et TERMINE ne changent jamais ici.
     */
    private void refreshStatus(Event event) {
        if (event.getStatus() == EventStatus.OUVERT && event.isFull()) {
            event.setStatus(EventStatus.COMPLET);
        } else if (event.getStatus() == EventStatus.COMPLET && !event.isFull()) {
            event.setStatus(EventStatus.OUVERT);
        }
    }

    private void ensureJoinable(Event event) {
        if (event.getStatus() == EventStatus.ANNULE) {
            throw conflict("Cet événement est annulé");
        }
        if (event.getStatus() == EventStatus.TERMINE
                || !LocalDateTime.of(event.getDate(), event.getHeure()).isAfter(LocalDateTime.now())) {
            throw conflict("Cet événement est déjà passé");
        }
    }

    private Event getEventForUpdate(Long id) {
        return eventRepository.findByIdForUpdate(id)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Événement introuvable avec l'id : " + id
                ));
    }

    private User requireUser(String currentUsername) {
        if (currentUsername == null || currentUsername.isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Utilisateur non authentifié"
            );
        }
        return userRepository.findByEmail(currentUsername)
                .or(() -> userRepository.findByLogin(currentUsername))
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED,
                        "Utilisateur introuvable"
                ));
    }

    /**
     * US-10 / US-23: Annulation d'un événement et notification des participants.
     */
    @Transactional
    public Event cancelEvent(Long id) {
        return cancelEvent(id, getCurrentUsername());
    }

    @Transactional
    public Event cancelEvent(Long id, String currentUsername) {
        Event event = getEventById(id);
        verifyCreator(event, currentUsername);

        // Avoid duplicate cancellation notifications.
        if (event.getStatus() == EventStatus.ANNULE) {
            return event;
        }

        event.setStatus(EventStatus.ANNULE);
        Event savedEvent = eventRepository.save(event);

        eventPublisher.publishEvent(
                new EventUpdateNotificationEvent(
                        event.getId(),
                        NotificationType.EVENT_CANCELLED,
                        "Cet événement a été annulé."
                )
        );

        return savedEvent;
    }

    /**
     * US-10: Suppression définitive d'un événement
     */
    public void deleteEvent(Long id) {
        deleteEvent(id, getCurrentUsername());
    }

    public void deleteEvent(Long id, String currentUsername) {
        Event event = getEventById(id);
        verifyCreator(event, currentUsername);
        if (messageRepository.existsByEventId(id) || notificationRepository.existsByEventId(id)) {
            throw conflict("Impossible de supprimer cet événement car il contient des messages ou des notifications. Utilisez l'annulation.");
        }
        eventRepository.delete(event);
    }

    public List<Event> getUpcomingEvents() {
        return eventRepository.findUpcoming(LocalDate.now(), LocalTime.now());
    }

    public List<Event> getMyEvents() {
        return getMyEvents(getCurrentUsername());
    }

    public List<Event> getMyEvents(String currentUsername) {
        User currentUser = requireUser(currentUsername);
        return eventRepository.findByCreator_IdOrderByDateDescHeureDesc(currentUser.getId());
    }

    private void verifyCreator(Event event, String currentUsername) {
        if (currentUsername == null || currentUsername.isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Utilisateur non authentifié"
            );
        }

        if (event.getCreator() == null) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Seul le créateur peut modifier ou supprimer cet événement"
            );
        }

        String creatorEmail = event.getCreator().getEmail();
        String creatorLogin = event.getCreator().getLogin();

        boolean isCreator =
                (creatorEmail != null && creatorEmail.equalsIgnoreCase(currentUsername))
                        || (creatorLogin != null && creatorLogin.equalsIgnoreCase(currentUsername));

        if (!isCreator) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Seul le créateur peut modifier ou supprimer cet événement"
            );
        }
    }

    private String getCurrentUsername() {
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated()
                || "anonymousUser".equals(auth.getPrincipal())) {
            return null;
        }
        return auth.getName();
    }

    private ResponseStatusException conflict(String message) {
        return new ResponseStatusException(HttpStatus.CONFLICT, message);
    }

    private ResponseStatusException badRequest(String message) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }
}
