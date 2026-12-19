package com.isport.backend.entity;

/**
 * Notification categories for iSport events.
 * ASSUMPTION - confirm with US-23 owner: final enum values for shared notification types.
 */
public enum NotificationType {
    NEW_MESSAGE,
    EVENT_UPDATED,
    EVENT_CANCELLED,
    EVENT_JOINED
}
