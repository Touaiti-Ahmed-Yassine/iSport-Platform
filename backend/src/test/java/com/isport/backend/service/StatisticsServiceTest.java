
package com.isport.backend.service;

import com.isport.backend.dto.StatisticsResponse;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class StatisticsServiceTest {

    @Mock
    private EventRepository eventRepository;

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private StatisticsService statisticsService;

    private User authenticatedUser;

    @BeforeEach
    void setUp() {
        authenticatedUser = new User();
        authenticatedUser.setLogin("ahmed");
        authenticatedUser.setEmail("ahmed@isport.tn");

        org.springframework.test.util.ReflectionTestUtils.setField(
                authenticatedUser, "id", 7L
        );
    }

    @Test
    void getMyStats_WhenUserHasActivity_ShouldReturnAllStatistics() {
        when(userRepository.findByEmail("ahmed@isport.tn"))
                .thenReturn(Optional.of(authenticatedUser));

        when(eventRepository.countCreatedByUser(7L)).thenReturn(5L);
        when(eventRepository.countJoinedByUser(7L)).thenReturn(8L);
        when(eventRepository.countUpcomingJoinedByUser(
                eq(7L), any(LocalDate.class), any(LocalTime.class)
        )).thenReturn(3L);
        when(eventRepository.countCompletedJoinedByUser(7L))
                .thenReturn(4L);

        StatisticsResponse result =
                statisticsService.getMyStats("ahmed@isport.tn");

        assertEquals(5L, result.eventsCreated());
        assertEquals(8L, result.eventsJoined());
        assertEquals(3L, result.upcomingEvents());
        assertEquals(4L, result.completedEvents());

        verify(userRepository).findByEmail("ahmed@isport.tn");
        verify(eventRepository).countCreatedByUser(7L);
        verify(eventRepository).countJoinedByUser(7L);
        verify(eventRepository).countUpcomingJoinedByUser(
                eq(7L), any(LocalDate.class), any(LocalTime.class)
        );
        verify(eventRepository).countCompletedJoinedByUser(7L);
    }

    @Test
    void getMyStats_WhenUserHasNoActivity_ShouldReturnZeroStatistics() {
        when(userRepository.findByEmail("ahmed@isport.tn"))
                .thenReturn(Optional.of(authenticatedUser));

        when(eventRepository.countCreatedByUser(7L)).thenReturn(0L);
        when(eventRepository.countJoinedByUser(7L)).thenReturn(0L);
        when(eventRepository.countUpcomingJoinedByUser(
                eq(7L), any(LocalDate.class), any(LocalTime.class)
        )).thenReturn(0L);
        when(eventRepository.countCompletedJoinedByUser(7L))
                .thenReturn(0L);

        StatisticsResponse result =
                statisticsService.getMyStats("ahmed@isport.tn");

        assertEquals(0L, result.eventsCreated());
        assertEquals(0L, result.eventsJoined());
        assertEquals(0L, result.upcomingEvents());
        assertEquals(0L, result.completedEvents());
    }

    @Test
    void getMyStats_WhenUserDoesNotExist_ShouldThrow401() {
        when(userRepository.findByEmail("unknown@isport.tn"))
                .thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> statisticsService.getMyStats("unknown@isport.tn")
        );

        assertEquals(HttpStatus.UNAUTHORIZED, exception.getStatusCode());

        verifyNoInteractions(eventRepository);
    }

    @Test
    void getMyStats_ShouldOnlyQueryAuthenticatedUserId() {
        when(userRepository.findByEmail("ahmed@isport.tn"))
                .thenReturn(Optional.of(authenticatedUser));

        when(eventRepository.countCreatedByUser(7L)).thenReturn(2L);
        when(eventRepository.countJoinedByUser(7L)).thenReturn(1L);
        when(eventRepository.countUpcomingJoinedByUser(
                eq(7L), any(LocalDate.class), any(LocalTime.class)
        )).thenReturn(1L);
        when(eventRepository.countCompletedJoinedByUser(7L))
                .thenReturn(0L);

        statisticsService.getMyStats("ahmed@isport.tn");

        verify(eventRepository).countCreatedByUser(7L);
        verify(eventRepository).countJoinedByUser(7L);
        verify(eventRepository).countUpcomingJoinedByUser(
                eq(7L), any(LocalDate.class), any(LocalTime.class)
        );
        verify(eventRepository).countCompletedJoinedByUser(7L);

        verify(eventRepository, never()).countCreatedByUser(99L);
        verify(eventRepository, never()).countJoinedByUser(99L);
    }
}
