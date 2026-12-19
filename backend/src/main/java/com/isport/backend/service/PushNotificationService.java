package com.isport.backend.service;

import com.isport.backend.entity.Notification;

/**
 * Clean abstraction for mobile push notification delivery (US-34).
 * ASSUMPTION - confirm with Ahmed Yassine: Firebase Cloud Messaging (FCM) is the planned
 * provider once credentials/service-account JSON are provisioned via environment variables.
 */
public interface PushNotificationService {

    /**
     * Sends a push notification for the given persistent notification record.
     * Implementations must never throw credentials or tokens into logs.
     */
    void sendPush(Notification notification);
}
