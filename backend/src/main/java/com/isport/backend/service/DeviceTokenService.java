package com.isport.backend.service;

import com.isport.backend.dto.notification.DeviceTokenRequest;
import com.isport.backend.dto.notification.DeviceTokenResponse;
import com.isport.backend.entity.DeviceToken;
import com.isport.backend.entity.User;
import com.isport.backend.repository.DeviceTokenRepository;
import com.isport.backend.repository.UserRepository;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

/**
 * Manages mobile push device token registration/revocation scoped to the authenticated user (US-34).
 */
@Service
public class DeviceTokenService {

    private final DeviceTokenRepository deviceTokenRepository;
    private final UserRepository userRepository;

    public DeviceTokenService(DeviceTokenRepository deviceTokenRepository,
                              UserRepository userRepository) {
        this.deviceTokenRepository = deviceTokenRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public DeviceTokenResponse registerToken(DeviceTokenRequest request) {
        return registerToken(request, getCurrentUsername());
    }

    @Transactional
    public DeviceTokenResponse registerToken(DeviceTokenRequest request, String username) {
        User currentUser = requireUser(username);
        String trimmedToken = request.token().trim();

        DeviceToken deviceToken = deviceTokenRepository.findByToken(trimmedToken)
                .orElseGet(DeviceToken::new);

        deviceToken.setToken(trimmedToken);
        deviceToken.setUser(currentUser);
        deviceToken.setPlatform(request.platform());
        deviceToken.setActive(true);

        return DeviceTokenResponse.from(deviceTokenRepository.save(deviceToken));
    }

    @Transactional
    public void deactivateToken(String token) {
        deactivateToken(token, getCurrentUsername());
    }

    @Transactional
    public void deactivateToken(String token, String username) {
        User currentUser = requireUser(username);
        DeviceToken deviceToken = deviceTokenRepository.findByToken(token.trim())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Token introuvable."));

        if (deviceToken.getUser() == null || !isSameUser(deviceToken.getUser(), currentUser)) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Vous ne pouvez pas supprimer le token d'un autre utilisateur."
            );
        }

        deviceToken.setActive(false);
        deviceTokenRepository.save(deviceToken);
    }

    @Transactional(readOnly = true)
    public List<DeviceToken> getActiveTokensForUser(Long userId) {
        return deviceTokenRepository.findByUserIdAndActiveTrue(userId);
    }

    private User requireUser(String username) {
        if (username == null || username.isBlank()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Authentification requise.");
        }
        return userRepository.findByEmail(username)
                .or(() -> userRepository.findByLogin(username))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Utilisateur introuvable."));
    }

    private String getCurrentUsername() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Authentification requise.");
        }
        return authentication.getName();
    }

    private boolean isSameUser(User a, User b) {
        if (a.getId() != null && b.getId() != null) {
            return a.getId().equals(b.getId());
        }
        return a.getEmail() != null && a.getEmail().equalsIgnoreCase(b.getEmail());
    }
}
