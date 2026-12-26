package com.isport.backend.service;

import com.isport.backend.dto.faq.FaqChatRequest;
import com.isport.backend.dto.faq.FaqChatResponse;
import org.springframework.stereotype.Service;

import java.text.Normalizer;
import java.util.List;
import java.util.Locale;
import java.util.Set;

import static com.isport.backend.service.FaqKnowledgeBase.Intent;
import static com.isport.backend.service.FaqKnowledgeBase.Language;

@Service
public class FaqService {

    private static final String UNKNOWN_ANSWER_EN =
            "I don't have verified information about that feature in iSport. "
                    + "Please contact the support team for confirmation.";

    private static final String UNKNOWN_ANSWER_FR =
            "Je ne dispose pas d'informations vérifiées sur cette fonctionnalité d'iSport. "
                    + "Veuillez contacter l'équipe de support pour obtenir une confirmation.";

    private static final String UNKNOWN_ANSWER_DERJA =
            "Ma 3andich ma3louma mou2akkda 3al fonctionnalité hedhi fi iSport. "
                    + "A7sen 7aja tes2el équipe support bech ya3tiwek réponse s7i7a.";

    private static final Set<String> GREETINGS = Set.of(
            "hi", "hello", "hey", "good morning", "good afternoon",
            "good evening", "bonjour", "bonsoir", "salut", "coucou",
            "salam", "aslema", "asslema", "ahla", "marhaba"
    );

    private static final Set<String> FOLLOW_UPS = Set.of(
            "and what about", "what about", "how about", "and if",
            "what if", "can i do that", "is that possible",
            "et pour", "et si", "et dans ce cas", "et apres",
            "w chnowa", "w ken", "ya3ni", "kifech baad"
    );

    private final FaqKnowledgeBase knowledgeBase;

    public FaqService(FaqKnowledgeBase knowledgeBase) {
        this.knowledgeBase = knowledgeBase;
    }

    public FaqChatResponse chat(String question) {
        return chat(question, List.of());
    }

    public FaqChatResponse chat(
            String question,
            List<FaqChatRequest.HistoryMessage> history
    ) {
        String normalized = normalize(question);

        if (normalized.isBlank()) {
            return response(unknownAnswer(detectLanguage(normalized)), "FAQ");
        }

        Language language = detectLanguage(normalized);

        if (isGreeting(normalized)) {
            return response(greeting(language), "FAQ");
        }

        Intent intent = detectIntent(normalized);

        // Resolve short follow-up questions using the last understood user intent.
        if (intent == null && isFollowUp(normalized)) {
            intent = previousIntent(history);
        }

        if (intent == null) {
            return response(unknownAnswer(language), "FAQ");
        }

        FaqKnowledgeBase.FaqEntry entry = knowledgeBase.find(intent);

        if (entry == null) {
            return response(unknownAnswer(language), "FAQ");
        }

        return response(entry.answer(language), "FAQ");
    }

    private Intent detectIntent(String q) {

        // Specific intents must be checked before broader ones.
        if (containsAny(q,
                "change password", "change my password", "reset password",
                "forgot password", "mot de passe", "changer le mot",
                "modifier le mot", "badal mot de passe", "nbadel mot de passe",
                "nheb nbadel password")) {
            return Intent.CHANGE_PASSWORD;
        }

        if (containsAny(q,
                "cancel event", "cancel an event", "cancel my event",
                "annuler evenement", "annuler un evenement", "annuler event",
                "yalghi event", "nalghi event")) {
            return Intent.CANCEL_EVENT;
        }

        if (containsAny(q,
                "delete event", "delete an event", "remove event",
                "supprimer evenement", "supprimer un evenement",
                "fasakh event", "nfasa5 event")) {
            return Intent.DELETE_EVENT;
        }

        if (containsAny(q,
                "edit event", "modify event", "update event",
                "modifier evenement", "modifier un evenement",
                "baddel event", "nbadel event")) {
            return Intent.EDIT_EVENT;
        }

        if (containsAny(q,
                "leave event", "leave an event", "quit event",
                "withdraw from event", "quitter evenement",
                "quitter un evenement", "desinscrire",
                "nokhrej men event", "n5arej men event")) {
            return Intent.LEAVE_EVENT;
        }

        if (containsAny(q,
                "join event", "join an event", "participate in event",
                "participer evenement", "rejoindre evenement",
                "rejoindre un evenement", "nparticipi", "nel7a9 event",
                "na7la9 event")) {
            return Intent.JOIN_EVENT;
        }

        if (containsAny(q,
                "create event", "create an event", "creating an event",
                "new event", "organize an event", "organise an event",
                "create a new event", "how to create event",
                "creer evenement", "creer un evenement",
                "organiser evenement", "organiser un evenement",
                "nheb naamel event", "kifech naamel event",
                "kifech ncreate event", "naamel event")) {
            return Intent.CREATE_EVENT;
        }

        if (containsAny(q,
                "search event", "search for an event", "search for events", "find events", "find event", "find an event",
                "look for event", "browse event", "event search",
                "rechercher evenement", "chercher evenement",
                "trouver evenement", "talwej 3al event",
                "nlawej 3al event", "kifech nal9a event")) {
            return Intent.SEARCH_EVENTS;
        }

        if (containsAny(q,
                "full event", "event is full", "event full",
                "no places left", "no spots left", "capacity",
                "evenement complet", "event complet",
                "plus de place", "ma famech blassa")) {
            return Intent.FULL_EVENT;
        }

        if (containsAny(q,
                "message", "messaging", "chat", "send a message",
                "send message", "messages", "messagerie",
                "envoyer message", "envoyer un message",
                "kifech nab3ath message")) {
            return Intent.MESSAGES;
        }

        if (containsAny(q,
                "notification", "notifications", "unread",
                "mark as read", "mark all as read",
                "notifications", "notifications",
                "ichaar", "notification")) {
            return Intent.NOTIFICATIONS;
        }

        if (containsAny(q,
                "statistics", "statistic", "my stats", "my activity",
                "dashboard stats", "statistiques", "mes statistiques",
                "statistiques mte3i", "stats mte3i")) {
            return Intent.STATISTICS;
        }

        if (containsAny(q,
                "edit profile", "update profile", "my profile",
                "profile information", "modifier profil",
                "modifier mon profil", "mon profil",
                "profil", "baddel profil", "nbadel profil")) {
            return Intent.PROFILE;
        }

        if (containsAny(q,
                "log in", "login", "sign in", "connexion",
                "connect to my account", "connecter",
                "kifech nconnecti", "kifech nod5ol")) {
            return Intent.LOGIN;
        }

        if (containsAny(q,
                "create account", "create an account", "register",
                "registration", "sign up", "make an account",
                "inscription", "inscrire", "creer compte",
                "creer un compte", "cree un compte",
                "comment cree un compte", "comment creer un compte",
                "ouvrir un compte",
                "kifech naamel compte", "nheb naamel compte",
                "kifech nsajel", "nheb nsajel")) {
            return Intent.ACCOUNT;
        }

        return null;
    }

    private Intent previousIntent(
            List<FaqChatRequest.HistoryMessage> history
    ) {
        if (history == null) {
            return null;
        }

        for (int i = history.size() - 1; i >= 0; i--) {
            FaqChatRequest.HistoryMessage message = history.get(i);

            if (message == null || !"user".equalsIgnoreCase(message.role())) {
                continue;
            }

            Intent previous = detectIntent(normalize(message.content()));

            if (previous != null) {
                return previous;
            }
        }

        return null;
    }

    private boolean isFollowUp(String q) {
        return containsAny(q, FOLLOW_UPS.toArray(String[]::new))
                || q.matches("^(and|also|but|so|then|et|mais|donc|w|zeda)\\b.*")
                || q.matches("^(how|what|why|when|where|can|do|is|est ce que|comment)\\b.{0,35}$");
    }

    private boolean isGreeting(String q) {
        return GREETINGS.contains(q)
                || q.matches("^(hi|hello|hey|bonjour|salut|aslema|salam)[.! ]*$");
    }

    private boolean containsAny(String text, String... values) {
        for (String value : values) {
            String normalizedValue = normalize(value);
            if (!normalizedValue.isBlank()
                    && (" " + text + " ").contains(" " + normalizedValue + " ")) {
                return true;
            }
        }
        return false;
    }

    private Language detectLanguage(String q) {
        if (q.matches(".*[\\u0600-\\u06FF].*")) {
            return Language.DERJA;
        }

        if (containsAny(q,
                "kifech", "chnowa", "nheb", "naamel", "nsajel",
                "nbadel", "talwej", "ma famech", "blassa",
                "bech", "ya3ni", "aslema", "salam", "mte3i")) {
            return Language.DERJA;
        }

        if (containsAny(q,
                "comment", "pourquoi", "quand", "ou", "est ce que",
                "creer", "compte", "evenement", "rejoindre",
                "participer", "mot de passe", "modifier",
                "annuler", "supprimer", "bonjour", "salut")) {
            return Language.FRENCH;
        }

        return Language.ENGLISH;
    }

    private String greeting(Language language) {
        return switch (language) {
            case FRENCH ->
                    "Bonjour ! Je suis l'assistant iSport. "
                            + "Je peux vous aider avec les comptes, les profils, "
                            + "les événements, les messages et les notifications. "
                            + "Comment puis-je vous aider ?";
            case DERJA ->
                    "Aslema ! Ena l'assistant iSport. "
                            + "Nnajjem n3awnek bel comptes, profils, events, messages w notifications. "
                            + "Chnowa t7eb tes2el ?";
            default ->
                    "Hello! I'm the iSport assistant. "
                            + "I can help with accounts, profiles, events, messaging and notifications. "
                            + "How can I help you?";
        };
    }

    private String unknownAnswer(Language language) {
        return switch (language) {
            case FRENCH -> UNKNOWN_ANSWER_FR;
            case DERJA -> UNKNOWN_ANSWER_DERJA;
            default -> UNKNOWN_ANSWER_EN;
        };
    }

    private String normalize(String text) {
        if (text == null) {
            return "";
        }

        return Normalizer.normalize(
                        text.toLowerCase(Locale.ROOT),
                        Normalizer.Form.NFD
                )
                .replaceAll("\\p{M}", "")
                .replaceAll("[^\\p{L}\\p{N} ]", " ")
                .replaceAll("\\s+", " ")
                .trim();
    }

    private FaqChatResponse response(String answer, String source) {
        return new FaqChatResponse(
                answer,
                List.of(
                        "How do I create an account?",
                        "How do I create an event?",
                        "How do I join an event?",
                        "How do I change my password?"
                ),
                source
        );
    }
}
