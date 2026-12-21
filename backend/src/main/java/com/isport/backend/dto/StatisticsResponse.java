package com.isport.backend.dto;

public record StatisticsResponse(
        long eventsCreated,
        long eventsJoined,
        long upcomingEvents,
        long completedEvents
) {
}