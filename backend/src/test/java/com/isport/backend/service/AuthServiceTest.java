
package com.isport.backend.service;

import com.isport.backend.dto.AuthResponse;
import com.isport.backend.dto.ChangePasswordRequest;
import com.isport.backend.dto.UpdateProfileRequest;
import com.isport.backend.entity.User;
import com.isport.backend.exception.AuthException;
import com.isport.backend.repository.UserRepository;
import com.isport.backend.security.JwtService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private JwtService jwtService;

    @InjectMocks
    private AuthService authService;

    private User user;

    @BeforeEach
    void setUp() {
        user = new User();
        ReflectionTestUtils.setField(user, "id", 1L);
        user.setLogin("raslen");
        user.setEmail("raslen@isport.tn");
        user.setPassword("encodedOldPass");
    }

    @Test
    void updateCurrentUser_ShouldNormalizeAndReturnFreshToken() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(userRepository.existsByLoginAndIdNot("raslen2", 1L))
                .thenReturn(false);
        when(userRepository.existsByEmailAndIdNot("new@isport.tn", 1L))
                .thenReturn(false);
        when(userRepository.save(any(User.class)))
                .thenAnswer(inv -> inv.getArgument(0));
        when(jwtService.generateToken("new@isport.tn"))
                .thenReturn("fresh-jwt");

        AuthResponse response = authService.updateCurrentUser(
                "raslen@isport.tn",
                new UpdateProfileRequest(
                        " raslen2 ",
                        " NEW@ISPORT.TN ",
                        null,
                        null
                )
        );

        assertEquals("raslen2", response.login());
        assertEquals("new@isport.tn", response.email());
        assertEquals("fresh-jwt", response.token());
    }

    @Test
    void updateCurrentUser_ShouldSaveTelephoneAndVille() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(userRepository.existsByLoginAndIdNot("raslen", 1L))
                .thenReturn(false);
        when(userRepository.existsByEmailAndIdNot("raslen@isport.tn", 1L))
                .thenReturn(false);
        when(userRepository.save(any(User.class)))
                .thenAnswer(inv -> inv.getArgument(0));
        when(jwtService.generateToken("raslen@isport.tn"))
                .thenReturn("fresh-jwt");

        authService.updateCurrentUser(
                "raslen@isport.tn",
                new UpdateProfileRequest(
                        "raslen",
                        "raslen@isport.tn",
                        "+21612345678",
                        "Tunis"
                )
        );

        assertEquals("+21612345678", user.getTelephone());
        assertEquals("Tunis", user.getVille());
        verify(userRepository).save(user);
    }

    @Test
    void updateCurrentUser_WhenDuplicateLogin_ShouldThrow409() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(userRepository.existsByLoginAndIdNot("taken", 1L))
                .thenReturn(true);

        AuthException ex = assertThrows(AuthException.class, () ->
                authService.updateCurrentUser(
                        "raslen@isport.tn",
                        new UpdateProfileRequest(
                                "taken",
                                "raslen@isport.tn",
                                null,
                                null
                        )
                )
        );

        assertEquals(HttpStatus.CONFLICT, ex.getStatus());
        verify(userRepository, never()).save(any());
    }

    @Test
    void updateCurrentUser_WhenDuplicateEmail_ShouldThrow409() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(userRepository.existsByLoginAndIdNot("raslen", 1L))
                .thenReturn(false);
        when(userRepository.existsByEmailAndIdNot("taken@isport.tn", 1L))
                .thenReturn(true);

        AuthException ex = assertThrows(AuthException.class, () ->
                authService.updateCurrentUser(
                        "raslen@isport.tn",
                        new UpdateProfileRequest(
                                "raslen",
                                "taken@isport.tn",
                                null,
                                null
                        )
                )
        );

        assertEquals(HttpStatus.CONFLICT, ex.getStatus());
        verify(userRepository, never()).save(any());
    }

    @Test
    void changePassword_WhenValid_ShouldEncodeAndSave() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(passwordEncoder.matches("OldPass123", "encodedOldPass"))
                .thenReturn(true);
        when(passwordEncoder.matches("NewPass123", "encodedOldPass"))
                .thenReturn(false);
        when(passwordEncoder.encode("NewPass123"))
                .thenReturn("encodedNewPass");

        authService.changePassword(
                "raslen@isport.tn",
                new ChangePasswordRequest(
                        "OldPass123",
                        "NewPass123",
                        "NewPass123"
                )
        );

        assertEquals("encodedNewPass", user.getPassword());
        verify(userRepository).save(user);
    }

    @Test
    void changePassword_WhenCurrentWrong_ShouldThrow401() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(passwordEncoder.matches("WrongPass", "encodedOldPass"))
                .thenReturn(false);

        AuthException ex = assertThrows(AuthException.class, () ->
                authService.changePassword(
                        "raslen@isport.tn",
                        new ChangePasswordRequest(
                                "WrongPass",
                                "NewPass123",
                                "NewPass123"
                        )
                )
        );

        assertEquals(HttpStatus.UNAUTHORIZED, ex.getStatus());
        verify(userRepository, never()).save(any());
    }

    @Test
    void changePassword_WhenConfirmationMismatch_ShouldThrow400() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(passwordEncoder.matches("OldPass123", "encodedOldPass"))
                .thenReturn(true);

        AuthException ex = assertThrows(AuthException.class, () ->
                authService.changePassword(
                        "raslen@isport.tn",
                        new ChangePasswordRequest(
                                "OldPass123",
                                "NewPass123",
                                "OtherPass123"
                        )
                )
        );

        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
    }

    @Test
    void changePassword_WhenWeakPassword_ShouldThrow400() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(passwordEncoder.matches("OldPass123", "encodedOldPass"))
                .thenReturn(true);

        AuthException ex = assertThrows(AuthException.class, () ->
                authService.changePassword(
                        "raslen@isport.tn",
                        new ChangePasswordRequest(
                                "OldPass123",
                                "weakpass",
                                "weakpass"
                        )
                )
        );

        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
    }

    @Test
    void changePassword_WhenSameAsCurrent_ShouldThrow400() {
        when(userRepository.findByEmail("raslen@isport.tn"))
                .thenReturn(Optional.of(user));
        when(passwordEncoder.matches("OldPass123", "encodedOldPass"))
                .thenReturn(true);

        AuthException ex = assertThrows(AuthException.class, () ->
                authService.changePassword(
                        "raslen@isport.tn",
                        new ChangePasswordRequest(
                                "OldPass123",
                                "OldPass123",
                                "OldPass123"
                        )
                )
        );

        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
    }
}
