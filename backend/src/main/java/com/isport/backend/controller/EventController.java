package com.isport.backend.controller;

import com.isport.backend.dto.event.EventUpdateRequest;
import com.isport.backend.entity.Event;
import com.isport.backend.service.EventService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/events")
public class EventController {

    private static final Logger log = LoggerFactory.getLogger(EventController.class);

    private final EventService eventService;

    public EventController(EventService eventService) {
        this.eventService = eventService;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public Event createEvent(@RequestBody Event event) {
        return eventService.createEvent(event);
    }

    @GetMapping("/upcoming")
    public List<Event> getUpcomingEvents() {
        return eventService.getUpcomingEvents();
    }

    @GetMapping("/my-events")
    public List<Event> getMyEvents() {
        return eventService.getMyEvents();
    }

    /**
     * US-07: Consulter les détails d'un événement
     */
    @GetMapping("/{id}")
    public Event getEventById(@PathVariable Long id) {
        return eventService.getEventById(id);
    }

    /**
     * US-09: Modifier un événement (réservé au créateur)
     */
    @PutMapping("/{id}")
    public Event updateEvent(@PathVariable Long id, @RequestBody EventUpdateRequest request) {
        return eventService.updateEvent(id, request);
    }

    /**
     * US-11: Rejoindre un événement
     */
    @PostMapping("/{id}/join")
    public Event joinEvent(@PathVariable Long id) {
        return eventService.joinEvent(id);
    }

    /**
     * US-12: Quitter un événement
     */
    @PostMapping("/{id}/leave")
    public Event leaveEvent(@PathVariable Long id) {
        return eventService.leaveEvent(id);
    }

    /**
     * US-10: Annuler un événement (soft cancel)
     */
    @PatchMapping("/{id}/cancel")
    public Event cancelEvent(@PathVariable Long id) {
        return eventService.cancelEvent(id);
    }

    /**
     * US-10: Supprimer un événement
     */
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteEvent(@PathVariable Long id) {
        eventService.deleteEvent(id);
    }

    @ExceptionHandler(org.springframework.web.server.ResponseStatusException.class)
    public org.springframework.http.ResponseEntity<java.util.Map<String, Object>> handleResponseStatus(
            org.springframework.web.server.ResponseStatusException ex) {
        return org.springframework.http.ResponseEntity.status(ex.getStatusCode())
                .body(java.util.Map.of("message", ex.getReason() != null ? ex.getReason() : ex.getMessage()));
    }

    @ExceptionHandler(Exception.class)
    public org.springframework.http.ResponseEntity<java.util.Map<String, Object>> handleAllExceptions(Exception ex) {
        log.error("Unexpected error in EventController", ex);
        return org.springframework.http.ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(java.util.Map.of("message", "Une erreur interne est survenue."));
    }
}
