package com.isport.backend.service;

import com.isport.backend.dto.PageResponse;
import com.isport.backend.dto.event.EventSearchCriteria;
import com.isport.backend.dto.event.EventSummaryResponse;
import com.isport.backend.entity.Event;
import com.isport.backend.repository.EventSearchRepository;
import com.isport.backend.repository.EventSpecifications;
import com.isport.backend.repository.SportRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalTime;

/**
 * US-14 à US-18 : recherche paginée d'événements.
 */
@Service
public class EventSearchService {

    public static final int DEFAULT_SIZE = 10;
    public static final int MAX_SIZE = 50;
    public static final int MAX_LIEU_LENGTH = 100;

    // Tri fixe : le plus proche d'abord, puis l'id pour un ordre stable entre les pages.
    static final Sort SORT = Sort.by(
            Sort.Order.asc("date"),
            Sort.Order.asc("heure"),
            Sort.Order.asc("id")
    );

    private final EventSearchRepository eventRepository;
    private final SportRepository sportRepository;
    private final Clock clock;

    @Autowired
    public EventSearchService(EventSearchRepository eventRepository, SportRepository sportRepository) {
        this(eventRepository, sportRepository, Clock.systemDefaultZone());
    }

    // Utilisé par les tests pour figer la date du jour.
    EventSearchService(EventSearchRepository eventRepository, SportRepository sportRepository, Clock clock) {
        this.eventRepository = eventRepository;
        this.sportRepository = sportRepository;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public PageResponse<EventSummaryResponse> search(EventSearchCriteria criteria, int page, int size) {
        validate(criteria, page, size);

        LocalDate today = LocalDate.now(clock);
        LocalTime now = LocalTime.now(clock);

        Pageable pageable = PageRequest.of(page, size, SORT);
        Page<Event> result = eventRepository.findAll(
                EventSpecifications.search(criteria, today, now),
                pageable
        );

        return PageResponse.from(result, EventSummaryResponse::from);
    }

    private void validate(EventSearchCriteria criteria, int page, int size) {
        if (page < 0) {
            throw badRequest("Le numéro de page doit être positif ou nul");
        }
        if (size < 1 || size > MAX_SIZE) {
            throw badRequest("La taille de page doit être comprise entre 1 et " + MAX_SIZE);
        }
        if (criteria.dateFrom() != null && criteria.dateTo() != null
                && criteria.dateFrom().isAfter(criteria.dateTo())) {
            throw badRequest("La date de début doit être antérieure ou égale à la date de fin");
        }
        if (criteria.lieu() != null && criteria.lieu().trim().length() > MAX_LIEU_LENGTH) {
            throw badRequest("Le lieu recherché ne doit pas dépasser " + MAX_LIEU_LENGTH + " caractères");
        }
        if (criteria.sportId() != null && !sportRepository.existsById(criteria.sportId())) {
            throw badRequest("Sport introuvable");
        }
    }

    private ResponseStatusException badRequest(String message) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }
}
