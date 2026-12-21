
package com.isport.backend.service;

import com.isport.backend.dto.StatisticsResponse;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.UserRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalTime;

@Service
@Transactional(readOnly = true)
public class StatisticsService {

    private final EventRepository eventRepository;
    private final UserRepository userRepository;

    public StatisticsService(
            EventRepository eventRepository,
            UserRepository userRepository
    ) {
        this.eventRepository = eventRepository;
        this.userRepository = userRepository;
    }

    public StatisticsResponse getMyStats(String email) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED,
                        "Utilisateur non authentifié."
                ));

        Long userId = user.getId();
        LocalDate today = LocalDate.now();
        LocalTime now = LocalTime.now();

        return new StatisticsResponse(
                eventRepository.countCreatedByUser(userId),
                eventRepository.countJoinedByUser(userId),
                eventRepository.countUpcomingJoinedByUser(userId, today, now),
                eventRepository.countCompletedJoinedByUser(userId)
        );
    }
}
