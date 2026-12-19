package com.isport.backend.dto.notification;

import com.isport.backend.entity.DevicePlatform;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Request payload to register or refresh a push device token (US-34).
 */
public record DeviceTokenRequest(
        @NotBlank(message = "Le token d'appareil est obligatoire.")
        @Size(max = 512, message = "Le token d'appareil est trop long.")
        String token,

        @NotNull(message = "La plateforme est obligatoire.")
        DevicePlatform platform
) {
}
