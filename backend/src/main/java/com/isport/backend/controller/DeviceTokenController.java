package com.isport.backend.controller;

import com.isport.backend.dto.notification.DeviceTokenRequest;
import com.isport.backend.dto.notification.DeviceTokenResponse;
import com.isport.backend.service.DeviceTokenService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;

/**
 * Push device token registration endpoints (US-34).
 * Protected by JWT via SecurityConfig.anyRequest().authenticated().
 *
 * ASSUMPTION - confirm with Ahmed Yassine: endpoint URLs and platform enum.
 */
@RestController
@RequestMapping("/api/notifications/device-tokens")
public class DeviceTokenController {

    private final DeviceTokenService deviceTokenService;

    public DeviceTokenController(DeviceTokenService deviceTokenService) {
        this.deviceTokenService = deviceTokenService;
    }

    @PostMapping
    public DeviceTokenResponse registerToken(@Valid @RequestBody DeviceTokenRequest request) {
        return deviceTokenService.registerToken(request);
    }

    @DeleteMapping("/{token}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deactivateToken(@PathVariable String token) {
        deviceTokenService.deactivateToken(token);
    }

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, Object>> handleResponseStatus(ResponseStatusException ex) {
        return ResponseEntity.status(ex.getStatusCode())
                .body(Map.of("message", ex.getReason() != null ? ex.getReason() : ex.getMessage()));
    }
}
