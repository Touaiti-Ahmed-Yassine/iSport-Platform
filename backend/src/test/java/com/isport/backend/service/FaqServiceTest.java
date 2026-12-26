package com.isport.backend.service;

import com.isport.backend.dto.faq.FaqChatRequest;
import com.isport.backend.dto.faq.FaqChatResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class FaqServiceTest {

    private FaqService faqService;

    @BeforeEach
    void setUp() {
        faqService = new FaqService(new FaqKnowledgeBase());
    }

    private FaqChatResponse ask(String question) {
        return faqService.chat(question);
    }

    @Test
    void shouldAnswerEnglishAccountQuestion() {
        FaqChatResponse response = ask("How do I create an account?");

        assertEquals("FAQ", response.source());
        assertTrue(response.answer().contains("registration"));
    }

    @Test
    void shouldAnswerFrenchAccountQuestionWithAccents() {
        FaqChatResponse response = ask("Comment créer un compte ?");

        assertTrue(response.answer().contains("Pour créer un compte"));
    }

    @Test
    void shouldAnswerFrenchAccountQuestionWithoutAccents() {
        FaqChatResponse response = ask("comment cree un compte");

        assertTrue(response.answer().contains("Pour créer un compte"));
    }

    @Test
    void shouldAnswerFrenchEventCreationQuestion() {
        FaqChatResponse response = ask("Comment créer un événement ?");

        assertTrue(response.answer().contains("Pour créer un événement"));
    }

    @Test
    void shouldAnswerEnglishEventCreationQuestion() {
        FaqChatResponse response = ask("How can I create a new event?");

        assertTrue(response.answer().contains("To create an event"));
    }

    @Test
    void shouldAnswerDerjaAccountQuestion() {
        FaqChatResponse response = ask("kifech naamel compte");

        assertTrue(response.answer().contains("Bech taamel compte"));
    }

    @Test
    void shouldAnswerDerjaEventCreationQuestion() {
        FaqChatResponse response = ask("kifech naamel event");

        assertTrue(response.answer().contains("Bech taamel event"));
    }

    @Test
    void shouldAnswerPasswordQuestionInFrench() {
        FaqChatResponse response = ask("Comment changer mon mot de passe ?");

        assertTrue(response.answer().contains("mot de passe actuel"));
    }

    @Test
    void shouldAnswerEventSearchQuestion() {
        FaqChatResponse response = ask("How can I search for an event?");

        assertTrue(response.answer().contains("filters"));
    }

    @Test
    void shouldRejectUnsupportedFeatureQuestion() {
        FaqChatResponse response = ask("Does iSport support cryptocurrency payments?");

        assertTrue(response.answer().contains("I don't have verified information"));
    }

    @Test
    void shouldNotConfuseCreatingAnAccountWithCreatingAnEvent() {
        FaqChatResponse response = ask("How do I create an event?");

        assertTrue(response.answer().contains("maximum participant capacity"));
        assertFalse(response.answer().contains("valid email address"));
    }

    @Test
    void shouldResolveFollowUpUsingPreviousQuestion() {
        List<FaqChatRequest.HistoryMessage> history = List.of(
                new FaqChatRequest.HistoryMessage(
                        "user",
                        "How do I create an event?"
                ),
                new FaqChatRequest.HistoryMessage(
                        "assistant",
                        "To create an event, provide its details."
                )
        );

        FaqChatResponse response = faqService.chat(
                "And what about the date?",
                history
        );

        assertTrue(response.answer().contains("date and time must be in the future"));
    }

    @Test
    void shouldNotResolveFollowUpWithoutRelevantHistory() {
        FaqChatResponse response = ask("And what about that?");

        assertTrue(response.answer().contains("I don't have verified information"));
    }

    @Test
    void shouldRespondToGreetingWithoutCallingAi() {
        FaqChatResponse response = ask("bonjour");

        assertTrue(response.answer().contains("Bonjour"));
        assertEquals("FAQ", response.source());
    }

    @Test
    void shouldAlwaysReturnSuggestions() {
        FaqChatResponse response = ask("How do I log in?");

        assertNotNull(response.suggestions());
        assertFalse(response.suggestions().isEmpty());
    }
}
