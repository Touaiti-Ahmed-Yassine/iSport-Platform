package com.isport.backend.controller;

import com.isport.backend.dto.PageResponse;
import com.isport.backend.dto.event.EventSearchCriteria;
import com.isport.backend.dto.event.EventSummaryResponse;
import com.isport.backend.service.EventSearchService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;

/**
 * US-14 à US-18 : recherche d'événements.
 *
 * GET /api/events/search?sportId=2&dateFrom=2026-12-20&dateTo=2026-12-27&lieu=menzah&page=0&size=10
 *
 * Route protégée par le JWT comme le reste de /api/events (voir SecurityConfig).
 * Le chemin littéral /search est prioritaire sur /{id} d'EventController.
 */
@RestController
@RequestMapping("/api/events/search")
public class EventSearchController {

    private final EventSearchService eventSearchService;

    public EventSearchController(EventSearchService eventSearchService) {
        this.eventSearchService = eventSearchService;
    }

    @GetMapping
    public PageResponse<EventSummaryResponse> search(
            @RequestParam(required = false) Long sportId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate dateFrom,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate dateTo,
            @RequestParam(required = false) String lieu,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "" + EventSearchService.DEFAULT_SIZE) int size
    ) {
        EventSearchCriteria criteria = new EventSearchCriteria(sportId, dateFrom, dateTo, lieu);
        return eventSearchService.search(criteria, page, size);
    }
}
