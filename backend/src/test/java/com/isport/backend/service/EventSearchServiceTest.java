package com.isport.backend.service;

import com.isport.backend.dto.PageResponse;
import com.isport.backend.dto.event.EventSearchCriteria;
import com.isport.backend.dto.event.EventSummaryResponse;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;
import com.isport.backend.entity.Sport;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventSearchRepository;
import com.isport.backend.repository.SportRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class EventSearchServiceTest {

    @Mock
    private EventSearchRepository eventRepository;

    @Mock
    private SportRepository sportRepository;

    private EventSearchService service;
    private Event football;

    @BeforeEach
    void setUp() {
        Clock fixed = Clock.fixed(Instant.parse("2026-12-19T10:00:00Z"), ZoneId.of("UTC"));
        service = new EventSearchService(eventRepository, sportRepository, fixed);

        User creator = new User();
        creator.setLogin("aymen");
        creator.setEmail("aymen@isport.tn");
        creator.setPassword("$2a$10$hash-qui-ne-doit-pas-sortir");

        Sport sport = new Sport("Football");

        football = new Event();
        football.setId(1L);
        football.setTitre("Five du samedi");
        football.setLieu("Complexe sportif El Menzah");
        football.setDate(LocalDate.of(2026, 12, 20));
        football.setHeure(LocalTime.of(18, 0));
        football.setMaxParticipants(10);
        football.setSport(sport);
        football.setStatus(EventStatus.OUVERT);
        football.setCreator(creator);
    }

    @SuppressWarnings("unchecked")
    private void repositoryReturns(List<Event> events, Pageable pageable, long total) {
        Page<Event> page = new PageImpl<>(events, pageable, total);
        when(eventRepository.findAll(any(Specification.class), any(Pageable.class))).thenReturn(page);
    }

    // --- US-14 / US-18 : résultat paginé et mapping ---

    @Test
    void search_ShouldReturnPageWithMetadata() {
        repositoryReturns(List.of(football), PageRequest.of(0, 10, EventSearchService.SORT), 1);

        PageResponse<EventSummaryResponse> result =
                service.search(new EventSearchCriteria(null, null, null, null), 0, 10);

        assertEquals(1, result.content().size());
        assertEquals(0, result.page());
        assertEquals(10, result.size());
        assertEquals(1, result.totalElements());
        assertEquals(1, result.totalPages());
        assertTrue(result.first());
        assertTrue(result.last());

        EventSummaryResponse row = result.content().get(0);
        assertEquals("Five du samedi", row.titre());
        assertEquals("Football", row.sport().name());
        assertEquals("aymen", row.creator().login());
    }

    @Test
    @SuppressWarnings("unchecked")
    void search_ShouldPassPageSizeAndSortToRepository() {
        repositoryReturns(List.of(), PageRequest.of(2, 5, EventSearchService.SORT), 0);

        service.search(new EventSearchCriteria(null, null, null, null), 2, 5);

        ArgumentCaptor<Pageable> captor = ArgumentCaptor.forClass(Pageable.class);
        verify(eventRepository).findAll(any(Specification.class), captor.capture());
        assertEquals(2, captor.getValue().getPageNumber());
        assertEquals(5, captor.getValue().getPageSize());
        assertEquals(EventSearchService.SORT, captor.getValue().getSort());
    }

    @Test
    void search_WhenNoResult_ShouldReturnEmptyPage() {
        repositoryReturns(List.of(), PageRequest.of(0, 10, EventSearchService.SORT), 0);

        PageResponse<EventSummaryResponse> result =
                service.search(new EventSearchCriteria(null, null, null, "lieu inconnu"), 0, 10);

        assertTrue(result.content().isEmpty());
        assertEquals(0, result.totalElements());
    }

    @Test
    void search_ShouldNotExposeCreatorEmailOrPassword() {
        repositoryReturns(List.of(football), PageRequest.of(0, 10, EventSearchService.SORT), 1);

        EventSummaryResponse row =
                service.search(new EventSearchCriteria(null, null, null, null), 0, 10).content().get(0);

        // CreatorSummary ne contient que id et login.
        assertEquals(2, EventSummaryResponse.CreatorSummary.class.getRecordComponents().length);
        assertFalse(row.toString().contains("$2a$10$"));
    }

    // --- US-14 : sport ---

    @Test
    void search_WhenSportExists_ShouldQueryRepository() {
        when(sportRepository.existsById(2L)).thenReturn(true);
        repositoryReturns(List.of(football), PageRequest.of(0, 10, EventSearchService.SORT), 1);

        PageResponse<EventSummaryResponse> result =
                service.search(new EventSearchCriteria(2L, null, null, null), 0, 10);

        assertEquals(1, result.content().size());
    }

    @Test
    @SuppressWarnings("unchecked")
    void search_WhenSportUnknown_ShouldThrow400() {
        when(sportRepository.existsById(99L)).thenReturn(false);

        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> service.search(new EventSearchCriteria(99L, null, null, null), 0, 10));

        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatusCode());
        verify(eventRepository, never()).findAll(any(Specification.class), any(Pageable.class));
    }

    // --- US-15 : dates ---

    @Test
    void search_WhenSameDateFromAndTo_ShouldBeAccepted() {
        repositoryReturns(List.of(football), PageRequest.of(0, 10, EventSearchService.SORT), 1);
        LocalDate day = LocalDate.of(2026, 12, 20);

        assertDoesNotThrow(() -> service.search(new EventSearchCriteria(null, day, day, null), 0, 10));
    }

    @Test
    void search_WhenDateFromAfterDateTo_ShouldThrow400() {
        EventSearchCriteria criteria = new EventSearchCriteria(
                null, LocalDate.of(2026, 12, 28), LocalDate.of(2026, 12, 20), null);

        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> service.search(criteria, 0, 10));

        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatusCode());
    }

    // --- US-16 : lieu ---

    @Test
    void search_WhenLieuTooLong_ShouldThrow400() {
        String longText = "a".repeat(EventSearchService.MAX_LIEU_LENGTH + 1);

        assertThrows(ResponseStatusException.class,
                () -> service.search(new EventSearchCriteria(null, null, null, longText), 0, 10));
    }

    // --- US-18 : pagination ---

    @Test
    void search_WhenNegativePage_ShouldThrow400() {
        assertThrows(ResponseStatusException.class,
                () -> service.search(new EventSearchCriteria(null, null, null, null), -1, 10));
    }

    @Test
    void search_WhenSizeOutOfRange_ShouldThrow400() {
        EventSearchCriteria none = new EventSearchCriteria(null, null, null, null);

        assertThrows(ResponseStatusException.class, () -> service.search(none, 0, 0));
        assertThrows(ResponseStatusException.class,
                () -> service.search(none, 0, EventSearchService.MAX_SIZE + 1));
    }

    @Test
    void search_LastPage_ShouldReportLast() {
        // 25 résultats, taille 10 : la page 2 est la dernière (5 éléments).
        repositoryReturns(List.of(football), PageRequest.of(2, 10, EventSearchService.SORT), 25);

        PageResponse<EventSummaryResponse> result =
                service.search(new EventSearchCriteria(null, null, null, null), 2, 10);

        assertEquals(3, result.totalPages());
        assertFalse(result.first());
        assertTrue(result.last());
    }
}
