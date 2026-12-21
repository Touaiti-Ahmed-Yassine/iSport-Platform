
package com.isport.backend.controller;

import com.isport.backend.dto.AuthResponse;
import com.isport.backend.dto.ChangePasswordRequest;
import com.isport.backend.dto.LoginRequest;
import com.isport.backend.dto.RegisterRequest;
import com.isport.backend.dto.StatisticsResponse;
import com.isport.backend.dto.UpdateProfileRequest;
import com.isport.backend.dto.UserResponse;
import com.isport.backend.service.AuthService;
import com.isport.backend.service.StatisticsService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;
    private final StatisticsService statisticsService;

    public AuthController(
            AuthService authService,
            StatisticsService statisticsService
    ) {
        this.authService = authService;
        this.statisticsService = statisticsService;
    }

    @PostMapping("/register")
    @ResponseStatus(HttpStatus.CREATED)
    public UserResponse register(@Valid @RequestBody RegisterRequest request) {
        return authService.register(request);
    }

    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest request) {
        return authService.login(request);
    }

    @GetMapping("/me")
    public UserResponse getCurrentUser(Authentication authentication) {
        return authService.getCurrentUser(authentication.getName());
    }

    @GetMapping("/me/stats")
    public StatisticsResponse getMyStats(Authentication authentication) {
        return statisticsService.getMyStats(authentication.getName());
    }

    @PutMapping("/me")
    public AuthResponse updateProfile(
            Authentication authentication,
            @Valid @RequestBody UpdateProfileRequest request
    ) {
        return authService.updateCurrentUser(authentication.getName(), request);
    }

    @PutMapping("/change-password")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void changePassword(
            Authentication authentication,
            @Valid @RequestBody ChangePasswordRequest request
    ) {
        authService.changePassword(authentication.getName(), request);
    }
}
