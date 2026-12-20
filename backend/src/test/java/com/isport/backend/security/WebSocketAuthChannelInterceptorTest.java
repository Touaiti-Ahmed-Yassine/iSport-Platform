package com.isport.backend.security;

import com.isport.backend.entity.Event;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessageDeliveryException;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.MessageBuilder;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class WebSocketAuthChannelInterceptorTest {

    @Mock
    private JwtService jwtService;

    @Mock
    private UserDetailsService userDetailsService;

    @Mock
    private UserRepository userRepository;

    @Mock
    private EventRepository eventRepository;

    @Mock
    private MessageChannel channel;

    @InjectMocks
    private WebSocketAuthChannelInterceptor interceptor;

    @Test
    void connect_WithoutBearerToken_ShouldThrow() {
        StompHeaderAccessor accessor = StompHeaderAccessor.create(StompCommand.CONNECT);
        Message<byte[]> msg = MessageBuilder.createMessage(new byte[0], accessor.getMessageHeaders());

        assertThrows(MessageDeliveryException.class, () -> interceptor.preSend(msg, channel));
    }

    @Test
    void connect_WithValidToken_ShouldSetUser() {
        StompHeaderAccessor accessor = StompHeaderAccessor.create(StompCommand.CONNECT);
        accessor.setNativeHeader("Authorization", "Bearer valid-jwt");
        accessor.setLeaveMutable(true);
        Message<byte[]> msg = MessageBuilder.createMessage(new byte[0], accessor.getMessageHeaders());

        UserDetails details = org.springframework.security.core.userdetails.User
                .withUsername("amine@isport.tn").password("x").authorities(List.of()).build();
        when(jwtService.extractUsername("valid-jwt")).thenReturn("amine@isport.tn");
        when(userDetailsService.loadUserByUsername("amine@isport.tn")).thenReturn(details);
        when(jwtService.isTokenValid("valid-jwt", "amine@isport.tn")).thenReturn(true);

        Message<?> result = interceptor.preSend(msg, channel);
        StompHeaderAccessor out = StompHeaderAccessor.wrap(result);
        assertNotNull(out.getUser());
        assertEquals("amine@isport.tn", out.getUser().getName());
    }

    @Test
    void subscribe_WhenParticipant_ShouldAllow() {
        User creator = new User();
        ReflectionTestUtils.setField(creator, "id", 1L);
        User participant = new User();
        ReflectionTestUtils.setField(participant, "id", 2L);
        participant.setLogin("maram");
        participant.setEmail("maram@isport.tn");

        Event event = new Event();
        event.setCreator(creator);
        event.addParticipant(participant);

        when(userRepository.findByEmail("maram@isport.tn")).thenReturn(Optional.of(participant));
        when(eventRepository.findById(42L)).thenReturn(Optional.of(event));

        StompHeaderAccessor accessor = StompHeaderAccessor.create(StompCommand.SUBSCRIBE);
        accessor.setDestination("/topic/events/42/messages");
        accessor.setUser(new UsernamePasswordAuthenticationToken("maram@isport.tn", null, List.of()));
        Message<byte[]> msg = MessageBuilder.createMessage(new byte[0], accessor.getMessageHeaders());

        assertDoesNotThrow(() -> interceptor.preSend(msg, channel));
    }

    @Test
    void subscribe_WhenNonParticipant_ShouldThrow() {
        User creator = new User();
        ReflectionTestUtils.setField(creator, "id", 1L);
        User intruder = new User();
        ReflectionTestUtils.setField(intruder, "id", 9L);
        intruder.setLogin("intruder");
        intruder.setEmail("intruder@isport.tn");

        Event event = new Event();
        event.setCreator(creator);

        when(userRepository.findByEmail("intruder@isport.tn")).thenReturn(Optional.of(intruder));
        when(eventRepository.findById(42L)).thenReturn(Optional.of(event));

        StompHeaderAccessor accessor = StompHeaderAccessor.create(StompCommand.SUBSCRIBE);
        accessor.setDestination("/topic/events/42/messages");
        accessor.setUser(new UsernamePasswordAuthenticationToken("intruder@isport.tn", null, List.of()));
        Message<byte[]> msg = MessageBuilder.createMessage(new byte[0], accessor.getMessageHeaders());

        assertThrows(MessageDeliveryException.class, () -> interceptor.preSend(msg, channel));
    }

    @Test
    void subscribe_WhenInvalidDestination_ShouldThrow() {
        StompHeaderAccessor accessor = StompHeaderAccessor.create(StompCommand.SUBSCRIBE);
        accessor.setDestination("/topic/secret");
        accessor.setUser(new UsernamePasswordAuthenticationToken("amine@isport.tn", null, List.of()));
        Message<byte[]> msg = MessageBuilder.createMessage(new byte[0], accessor.getMessageHeaders());

        assertThrows(MessageDeliveryException.class, () -> interceptor.preSend(msg, channel));
    }

    @Test
    void send_ShouldAlwaysBeRejected() {
        StompHeaderAccessor accessor = StompHeaderAccessor.create(StompCommand.SEND);
        accessor.setDestination("/app/events/1/messages");
        Message<byte[]> msg = MessageBuilder.createMessage(new byte[0], accessor.getMessageHeaders());

        assertThrows(MessageDeliveryException.class, () -> interceptor.preSend(msg, channel));
    }
}
