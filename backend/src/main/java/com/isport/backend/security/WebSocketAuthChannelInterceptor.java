package com.isport.backend.security;

import com.isport.backend.entity.Event;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.UserRepository;
import io.jsonwebtoken.JwtException;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessageDeliveryException;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.messaging.support.MessageHeaderAccessor;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.stereotype.Component;

import java.security.Principal;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 99)
public class WebSocketAuthChannelInterceptor implements ChannelInterceptor {

    private static final Pattern EVENT_MESSAGES_TOPIC =
            Pattern.compile("^/topic/events/(\\d+)/messages$");

    private final JwtService jwtService;
    private final UserDetailsService userDetailsService;
    private final UserRepository userRepository;
    private final EventRepository eventRepository;

    public WebSocketAuthChannelInterceptor(
            JwtService jwtService,
            UserDetailsService userDetailsService,
            UserRepository userRepository,
            EventRepository eventRepository
    ) {
        this.jwtService = jwtService;
        this.userDetailsService = userDetailsService;
        this.userRepository = userRepository;
        this.eventRepository = eventRepository;
    }

    @Override
    public Message<?> preSend(Message<?> message, MessageChannel channel) {
        StompHeaderAccessor accessor =
                MessageHeaderAccessor.getAccessor(message, StompHeaderAccessor.class);

        if (accessor == null || accessor.getCommand() == null) {
            return message;
        }

        StompCommand command = accessor.getCommand();

        if (StompCommand.CONNECT.equals(command)) {
            authenticateConnect(message, accessor);
        } else if (StompCommand.SUBSCRIBE.equals(command)) {
            authorizeSubscribe(message, accessor);
        } else if (StompCommand.SEND.equals(command)) {
            throw new MessageDeliveryException(
                    message,
                    "Envoi direct WebSocket désactivé : utilisez POST /api/events/{eventId}/messages"
            );
        }

        return message;
    }

    private void authenticateConnect(Message<?> message, StompHeaderAccessor accessor) {
        String authHeader = accessor.getFirstNativeHeader("Authorization");
        if (authHeader == null) {
            authHeader = accessor.getFirstNativeHeader("authorization");
        }

        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            throw new MessageDeliveryException(
                    message,
                    "Token JWT requis pour la connexion WebSocket"
            );
        }

        String jwt = authHeader.substring(7).trim();
        if (jwt.isEmpty()) {
            throw new MessageDeliveryException(
                    message,
                    "Token JWT vide"
            );
        }

        try {
            String email = jwtService.extractUsername(jwt);
            if (email == null || email.isBlank()) {
                throw new MessageDeliveryException(message, "Token JWT invalide");
            }

            UserDetails userDetails = userDetailsService.loadUserByUsername(email);

            if (!jwtService.isTokenValid(jwt, userDetails.getUsername())) {
                throw new MessageDeliveryException(message, "Token JWT invalide ou expiré");
            }

            UsernamePasswordAuthenticationToken authToken =
                    new UsernamePasswordAuthenticationToken(
                            userDetails,
                            null,
                            userDetails.getAuthorities()
                    );

            accessor.setUser(authToken);
        } catch (JwtException | IllegalArgumentException | AuthenticationException ex) {
            throw new MessageDeliveryException(message, "Token JWT invalide ou expiré");
        }
    }

    private void authorizeSubscribe(Message<?> message, StompHeaderAccessor accessor) {
        Principal principal = accessor.getUser();
        if (principal == null || principal.getName() == null || principal.getName().isBlank()) {
            throw new MessageDeliveryException(message, "Authentification WebSocket requise");
        }

        String destination = accessor.getDestination();
        if (destination == null) {
            throw new MessageDeliveryException(message, "Destination WebSocket manquante");
        }

        Matcher matcher = EVENT_MESSAGES_TOPIC.matcher(destination);
        if (!matcher.matches()) {
            throw new MessageDeliveryException(message, "Destination WebSocket non autorisée");
        }

        Long eventId;
        try {
            eventId = Long.parseLong(matcher.group(1));
        } catch (NumberFormatException ex) {
            throw new MessageDeliveryException(message, "Identifiant d'événement invalide");
        }

        User user = userRepository.findByEmail(principal.getName())
                .orElseThrow(() -> new MessageDeliveryException(message, "Utilisateur introuvable"));

        Event event = eventRepository.findById(eventId)
                .orElseThrow(() -> new MessageDeliveryException(message, "Événement introuvable"));

        boolean isCreator = event.getCreator() != null
                && user.getId() != null
                && user.getId().equals(event.getCreator().getId());

        // TODO: brancher la vérification des participants inscrits dès que la relation de participation existe
        if (!isCreator) {
            throw new MessageDeliveryException(
                    message,
                    "Vous devez être créateur ou participant de cet événement pour rejoindre ce chat"
            );
        }
    }
}