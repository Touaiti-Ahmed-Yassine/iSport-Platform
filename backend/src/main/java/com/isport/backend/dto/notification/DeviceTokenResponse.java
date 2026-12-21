package com.isport.backend.dto.notification;

import com.isport.backend.entity.DevicePlatform;
import com.isport.backend.entity.DeviceToken;

/**
 * Response payload for a registered push device token (US-34).
 */
public record DeviceTokenResponse(
        Long id,
        String token,
        DevicePlatform platform,
        boolean active
) {
    public static DeviceTokenResponse from(DeviceToken entity) {
        return new DeviceTokenResponse(
                entity.getId(),
                entity.getToken(),
                entity.getPlatform(),
                entity.isActive()
        );
    }
}
