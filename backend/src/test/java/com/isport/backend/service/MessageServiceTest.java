package com.isport.backend.service;

import com.isport.backend.dto.message.MessageResponse;
import com.isport.backend.dto.message.SendMessageRequest;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.Message;
import com.isport.backend.entity.User;
import com.isport.backend.event.NewMessageNotificationEvent;
import com.isport.backend.exception.MessageException;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.MessageRepository;
import com.isport.backend.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.messaging.simp.SimpMessagingTemplate;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class MessageServiceTest {

    @Mock
    private MessageRepository messageRepository;

    @Mock
    private EventRepository eventRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private SimpMessagingTemplate messagingTemplate;

    @Mock
    private ApplicationEventPublisher eventPublisher;

    @InjectMocks
    private MessageService messageService;

    @Test
    void shouldSendMessage_whenCreatorIsAuthorized() {
        User sender = mock(User.class);
        when(sender.getId()).thenReturn(1L);
        when(sender.getLogin()).thenReturn("amine");

        Event event = mock(Event.class);
        when(event.getId()).thenReturn(10L);
        when(event.getCreator()).thenReturn(sender);

        when(userRepository.findByEmail("amine@isport.tn")).thenReturn(Optional.of(sender));
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(messageRepository.save(any(Message.class))).thenAnswer(invocation -> invocation.getArgument(0));

        MessageResponse response = messageService.sendMessage(
            10L,
            "amine@isport.tn",
            new SendMessageRequest("  Salut l'équipe !  ")
        );

        ArgumentCaptor<Message> captor = ArgumentCaptor.forClass(Message.class);
        verify(messageRepository).save(captor.capture());
        verify(eventPublisher).publishEvent(any(NewMessageNotificationEvent.class));
        verify(messagingTemplate).convertAndSend("/topic/events/10/messages", response);

        assertThat(captor.getValue().getContent()).isEqualTo("Salut l'équipe !");
        assertThat(captor.getValue().getEvent()).isSameAs(event);
        assertThat(captor.getValue().getSender()).isSameAs(sender);
        assertThat(response.eventId()).isEqualTo(10L);
        assertThat(response.senderId()).isEqualTo(1L);
        assertThat(response.senderName()).isEqualTo("amine");
        assertThat(response.content()).isEqualTo("Salut l'équipe !");
        assertThat(response.createdAt()).isNotNull();
    }

    @Test
    void shouldThrowBadRequest_whenContentIsBlank() {
        assertThatThrownBy(() -> messageService.sendMessage(
            10L,
            "amine@isport.tn",
            new SendMessageRequest("   ")
        ))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.BAD_REQUEST));

        verifyNoInteractions(messageRepository, eventRepository, userRepository, messagingTemplate);
    }

    @Test
    void shouldThrowBadRequest_whenContentExceedsMaxLength() {
        String tooLong = "a".repeat(1001);

        assertThatThrownBy(() -> messageService.sendMessage(
            10L,
            "amine@isport.tn",
            new SendMessageRequest(tooLong)
        ))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.BAD_REQUEST));

        verifyNoInteractions(messageRepository, eventRepository, userRepository, messagingTemplate);
    }

    @Test
    void shouldThrowNotFound_whenEventDoesNotExist() {
        User sender = mock(User.class);
        when(userRepository.findByEmail("amine@isport.tn")).thenReturn(Optional.of(sender));
        when(eventRepository.findById(999L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> messageService.sendMessage(
            999L,
            "amine@isport.tn",
            new SendMessageRequest("Bonjour")
        ))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.NOT_FOUND));

        verify(messageRepository, never()).save(any());
        verifyNoInteractions(messagingTemplate);
    }

    @Test
    void shouldThrowForbidden_whenUserIsNotAuthorized() {
        User sender = mock(User.class);
        User creator = mock(User.class);
        when(sender.getId()).thenReturn(2L);
        when(creator.getId()).thenReturn(1L);

        Event event = mock(Event.class);
        when(event.getCreator()).thenReturn(creator);

        when(userRepository.findByEmail("intrus@isport.tn")).thenReturn(Optional.of(sender));
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));

        assertThatThrownBy(() -> messageService.sendMessage(
            10L,
            "intrus@isport.tn",
            new SendMessageRequest("Message non autorisé")
        ))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.FORBIDDEN));

        verify(messageRepository, never()).save(any());
        verifyNoInteractions(messagingTemplate);
    }

    @Test
    void shouldThrowUnauthorized_whenUserDoesNotExist() {
        when(userRepository.findByEmail("ghost@isport.tn")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> messageService.sendMessage(
            10L,
            "ghost@isport.tn",
            new SendMessageRequest("Test")
        ))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.UNAUTHORIZED));

        verifyNoInteractions(eventRepository, messageRepository, messagingTemplate);
    }

    @Test
    void shouldReturnMessagesOrdered_whenCreatorIsAuthorized() {
        User sender = mock(User.class);
        when(sender.getId()).thenReturn(1L);
        when(sender.getLogin()).thenReturn("amine");

        Event event = mock(Event.class);
        when(event.getId()).thenReturn(10L);
        when(event.getCreator()).thenReturn(sender);

        Message first = new Message("Premier message", event, sender);
        Message second = new Message("Deuxième message", event, sender);

        when(userRepository.findByEmail("amine@isport.tn")).thenReturn(Optional.of(sender));
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(messageRepository.findByEventIdOrderByCreatedAtAsc(10L)).thenReturn(List.of(first, second));

        List<MessageResponse> responses = messageService.getMessages(10L, "amine@isport.tn");

        assertThat(responses).hasSize(2);
        assertThat(responses.get(0).content()).isEqualTo("Premier message");
        assertThat(responses.get(1).content()).isEqualTo("Deuxième message");
        assertThat(responses.get(0).senderName()).isEqualTo("amine");
        assertThat(responses.get(0).eventId()).isEqualTo(10L);
        assertThat(responses.get(0).senderId()).isEqualTo(1L);
        verifyNoInteractions(messagingTemplate);
    }

    @Test
    void shouldReturnEmptyList_whenEventHasNoMessages() {
        User sender = mock(User.class);
        when(sender.getId()).thenReturn(1L);

        Event event = mock(Event.class);
        when(event.getCreator()).thenReturn(sender);

        when(userRepository.findByEmail("amine@isport.tn")).thenReturn(Optional.of(sender));
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(messageRepository.findByEventIdOrderByCreatedAtAsc(10L)).thenReturn(List.of());

        List<MessageResponse> responses = messageService.getMessages(10L, "amine@isport.tn");

        assertThat(responses).isEmpty();
        verifyNoInteractions(messagingTemplate);
    }

    @Test
    void shouldThrowUnauthorized_whenUserIdentifierIsBlankOnGetMessages() {
        assertThatThrownBy(() -> messageService.getMessages(10L, "   "))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.UNAUTHORIZED));

        verifyNoInteractions(messageRepository, eventRepository, userRepository, messagingTemplate);
    }

    @Test
    void shouldThrowNotFound_whenEventDoesNotExistOnGetMessages() {
        User sender = mock(User.class);
        when(userRepository.findByEmail("amine@isport.tn")).thenReturn(Optional.of(sender));
        when(eventRepository.findById(999L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> messageService.getMessages(999L, "amine@isport.tn"))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.NOT_FOUND));

        verifyNoInteractions(messageRepository, messagingTemplate);
    }

    @Test
    void shouldThrowForbidden_whenUserIsNotAuthorizedOnGetMessages() {
        User sender = mock(User.class);
        User creator = mock(User.class);
        when(sender.getId()).thenReturn(2L);
        when(creator.getId()).thenReturn(1L);

        Event event = mock(Event.class);
        when(event.getCreator()).thenReturn(creator);

        when(userRepository.findByEmail("intrus@isport.tn")).thenReturn(Optional.of(sender));
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));

        assertThatThrownBy(() -> messageService.getMessages(10L, "intrus@isport.tn"))
            .isInstanceOf(MessageException.class)
            .satisfies(ex -> assertThat(((MessageException) ex).getStatus()).isEqualTo(HttpStatus.FORBIDDEN));

        verifyNoInteractions(messageRepository, messagingTemplate);
    }

    @Test
    void shouldSendMessageAndPublishNotificationEvent_whenParticipantIsAuthorized() {
        User creator = mock(User.class);
        User participant = mock(User.class);
        when(creator.getId()).thenReturn(1L);
        when(participant.getId()).thenReturn(2L);
        when(participant.getLogin()).thenReturn("maram");

        Event event = mock(Event.class);
        when(event.getId()).thenReturn(10L);
        when(event.getCreator()).thenReturn(creator);
        when(event.hasParticipant(participant)).thenReturn(true);

        when(userRepository.findByEmail("maram@isport.tn")).thenReturn(Optional.of(participant));
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(messageRepository.save(any(Message.class))).thenAnswer(invocation -> invocation.getArgument(0));

        MessageResponse response = messageService.sendMessage(
            10L,
            "maram@isport.tn",
            new SendMessageRequest("Présente !")
        );

        assertThat(response.senderName()).isEqualTo("maram");
        ArgumentCaptor<NewMessageNotificationEvent> eventCaptor =
            ArgumentCaptor.forClass(NewMessageNotificationEvent.class);
        verify(eventPublisher).publishEvent(eventCaptor.capture());
        assertThat(eventCaptor.getValue().eventId()).isEqualTo(10L);
        assertThat(eventCaptor.getValue().sender()).isSameAs(participant);
        assertThat(eventCaptor.getValue().content()).isEqualTo("Présente !");
    }

    @Test
    void shouldReturnMessages_whenParticipantIsAuthorized() {
        User creator = mock(User.class);
        User participant = mock(User.class);
        when(creator.getId()).thenReturn(1L);
        when(participant.getId()).thenReturn(2L);
        when(participant.getLogin()).thenReturn("maram");

        Event event = mock(Event.class);
        when(event.getId()).thenReturn(10L);
        when(event.getCreator()).thenReturn(creator);
        when(event.hasParticipant(participant)).thenReturn(true);

        Message message = new Message("On commence à 18h", event, participant);
        when(userRepository.findByEmail("maram@isport.tn")).thenReturn(Optional.of(participant));
        when(eventRepository.findById(10L)).thenReturn(Optional.of(event));
        when(messageRepository.findByEventIdOrderByCreatedAtAsc(10L)).thenReturn(List.of(message));

        List<MessageResponse> responses = messageService.getMessages(10L, "maram@isport.tn");

        assertThat(responses).hasSize(1);
        assertThat(responses.get(0).senderName()).isEqualTo("maram");
    }
}