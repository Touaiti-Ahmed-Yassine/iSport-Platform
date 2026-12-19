package com.isport.backend.service;

import com.isport.backend.dto.notification.DeviceTokenRequest;
import com.isport.backend.dto.notification.DeviceTokenResponse;
import com.isport.backend.entity.DevicePlatform;
import com.isport.backend.entity.DeviceToken;
import com.isport.backend.entity.User;
import com.isport.backend.repository.DeviceTokenRepository;
import com.isport.backend.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class DeviceTokenServiceTest {

    @Mock
    private DeviceTokenRepository deviceTokenRepository;

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private DeviceTokenService deviceTokenService;

    private User owner;
    private User otherUser;

    @BeforeEach
    void setUp() {
        owner = new User();
        ReflectionTestUtils.setField(owner, "id", 1L);
        owner.setLogin("aymen");
        owner.setEmail("aymen@isport.tn");

        otherUser = new User();
        ReflectionTestUtils.setField(otherUser, "id", 2L);
        otherUser.setLogin("amine");
        otherUser.setEmail("amine@isport.tn");
    }

    @Test
    void registerToken_NewToken_ShouldSaveActiveTokenForCurrentUser() {
        when(userRepository.findByEmail("aymen@isport.tn")).thenReturn(Optional.of(owner));
        when(deviceTokenRepository.findByToken("tok-abc")).thenReturn(Optional.empty());
        when(deviceTokenRepository.save(any(DeviceToken.class))).thenAnswer(inv -> inv.getArgument(0));

        DeviceTokenResponse res = deviceTokenService.registerToken(
                new DeviceTokenRequest("tok-abc", DevicePlatform.ANDROID),
                "aymen@isport.tn"
        );

        assertEquals("tok-abc", res.token());
        assertEquals(DevicePlatform.ANDROID, res.platform());
        assertTrue(res.active());
        verify(deviceTokenRepository).save(any(DeviceToken.class));
    }

    @Test
    void deactivateToken_WhenOwner_ShouldSetInactive() {
        DeviceToken existing = new DeviceToken();
        existing.setToken("tok-abc");
        existing.setUser(owner);
        existing.setActive(true);

        when(userRepository.findByEmail("aymen@isport.tn")).thenReturn(Optional.of(owner));
        when(deviceTokenRepository.findByToken("tok-abc")).thenReturn(Optional.of(existing));

        deviceTokenService.deactivateToken("tok-abc", "aymen@isport.tn");

        assertFalse(existing.isActive());
        verify(deviceTokenRepository).save(existing);
    }

    @Test
    void deactivateToken_WhenDifferentUser_ShouldThrow403() {
        DeviceToken existing = new DeviceToken();
        existing.setToken("tok-abc");
        existing.setUser(owner);
        existing.setActive(true);

        when(userRepository.findByEmail("amine@isport.tn")).thenReturn(Optional.of(otherUser));
        when(deviceTokenRepository.findByToken("tok-abc")).thenReturn(Optional.of(existing));

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> deviceTokenService.deactivateToken("tok-abc", "amine@isport.tn")
        );

        assertEquals(HttpStatus.FORBIDDEN, ex.getStatusCode());
        assertTrue(existing.isActive());
        verify(deviceTokenRepository, never()).save(any());
    }
}
