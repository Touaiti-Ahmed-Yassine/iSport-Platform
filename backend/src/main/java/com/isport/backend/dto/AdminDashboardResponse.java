package com.isport.backend.dto;

public record AdminDashboardResponse(
        long totalUsers,
        long totalAdmins,
        long totalEvents,
        long upcomingEvents,
        long completedEvents,
        long cancelledEvents
) {
}