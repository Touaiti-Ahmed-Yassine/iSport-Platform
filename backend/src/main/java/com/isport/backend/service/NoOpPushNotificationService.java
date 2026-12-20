package com.isport.backend.service;

import com.isport.backend.entity.Notification;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

/**
 * Safe placeholder push provider used until FCM credentials are configured (US-34).
 * ASSUMPTION - confirm with Ahmed Yassine: replace/override this bean with an FCM
 * implementation when FCM_CREDENTIALS_PATH or provider keys are provided.
 */
@Service
public class NoOpPushNotificationService implements PushNotificationService {

    private static final Logger log = LoggerFactory.getLogger(NoOpPushNotificationService.class);

    @Override
    public void sendPush(Notification notification) {
        if (notification == null || notification.getRecipient() == null) {
            return;
        }
        log.debug(
                "Push delivery skipped (placeholder provider): notificationId={}, eventId={}",
                notification.getId(),
                notification.getEvent() != null ? notification.getEvent().getId() : null
        );
    }
}
