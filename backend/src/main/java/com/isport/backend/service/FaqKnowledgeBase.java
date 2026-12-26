package com.isport.backend.service;

import org.springframework.stereotype.Component;

import java.util.List;

@Component
public class FaqKnowledgeBase {

    public enum Intent {
        ACCOUNT,
        LOGIN,
        PROFILE,
        CHANGE_PASSWORD,
        CREATE_EVENT,
        SEARCH_EVENTS,
        JOIN_EVENT,
        LEAVE_EVENT,
        EDIT_EVENT,
        CANCEL_EVENT,
        DELETE_EVENT,
        FULL_EVENT,
        MESSAGES,
        NOTIFICATIONS,
        STATISTICS
    }

    public enum Language {
        ENGLISH,
        FRENCH,
        DERJA
    }

    public record FaqEntry(
            Intent intent,
            String question,
            String english,
            String french,
            String derja
    ) {
        public String answer(Language language) {
            return switch (language) {
                case FRENCH -> french;
                case DERJA -> derja;
                default -> english;
            };
        }
    }

    private final List<FaqEntry> entries = List.of(
            new FaqEntry(
                    Intent.ACCOUNT,
                    "How do I create an account?",
                    "To create an account, use the registration option on the public landing page. "
                            + "Provide a username between 3 and 50 characters, a valid email address, "
                            + "a password between 8 and 100 characters, and confirm your password.",
                    "Pour créer un compte, utilisez l'option d'inscription sur la page d'accueil. "
                            + "Saisissez un nom d'utilisateur de 3 à 50 caractères, une adresse e-mail valide, "
                            + "un mot de passe de 8 à 100 caractères et confirmez-le.",
                    "Bech taamel compte, emchi lel inscription fi page d'accueil. "
                            + "Aatini username bin 3 w 50 caractères, email s7i7, mot de passe bin 8 w 100 caractères, "
                            + "w aawed ekteb el mot de passe bech taakkedou."
            ),
            new FaqEntry(
                    Intent.LOGIN,
                    "How do I log in?",
                    "Open the login page and enter the email address and password associated with your account.",
                    "Ouvrez la page de connexion et saisissez l'adresse e-mail et le mot de passe de votre compte.",
                    "Emchi lel connexion w ekteb email mteek w mot de passe mteek."
            ),
            new FaqEntry(
                    Intent.PROFILE,
                    "How can I edit my profile?",
                    "You can update your username, email address, phone number and city in your profile. "
                            + "You must be signed in.",
                    "Vous pouvez modifier votre nom d'utilisateur, votre adresse e-mail, votre numéro de téléphone "
                            + "et votre ville depuis votre profil. Vous devez être connecté.",
                    "Tnajjem tbaddel username, email, téléphone w el mdina mteek men profil. "
                            + "Lazem tkoun connecté."
            ),
            new FaqEntry(
                    Intent.CHANGE_PASSWORD,
                    "How do I change my password?",
                    "You must be signed in and provide your current password, a new password and its confirmation. "
                            + "The new password must contain 8 to 100 characters, including an uppercase letter, "
                            + "a lowercase letter and a digit. It must differ from your current password.",
                    "Vous devez être connecté et saisir votre mot de passe actuel, un nouveau mot de passe "
                            + "et sa confirmation. Le nouveau mot de passe doit contenir entre 8 et 100 caractères, "
                            + "avec une majuscule, une minuscule et un chiffre. Il doit être différent de l'ancien.",
                    "Lazem tkoun connecté. Ekteb el mot de passe el 9dim, baad el jdid w confirmation. "
                            + "El jdid lazmou 8 lel 100 caractères, fih lettre majuscule, minuscule w chiffre, "
                            + "w ykoun different 3al 9dim."
            ),
            new FaqEntry(
                    Intent.CREATE_EVENT,
                    "How do I create an event?",
                    "To create an event, provide a title, location, date, time, sport and maximum participant capacity. "
                            + "The date and time must be in the future, and the capacity must be at least one. "
                            + "The event creator is taken from your signed-in account.",
                    "Pour créer un événement, indiquez un titre, un lieu, une date, une heure, un sport "
                            + "et un nombre maximal de participants. La date et l'heure doivent être dans le futur "
                            + "et la capacité doit être d'au moins une personne. Le créateur est associé au compte connecté.",
                    "Bech taamel event, 7ot titre, blassa, date, wa9t, sport w max participants. "
                            + "Date w wa9t lazm ykounou fel mosta9bel, w max participants akther men zero. "
                            + "El event yetrabet bel compte elli connecté bih."
            ),
            new FaqEntry(
                    Intent.SEARCH_EVENTS,
                    "How do I find events?",
                    "The event search supports filters for sport, a date range and location. "
                            + "You can also browse the upcoming-events section.",
                    "La recherche d'événements permet de filtrer par sport, période et lieu. "
                            + "Vous pouvez également consulter la section des événements à venir.",
                    "Tnajjem talawej 3al events bel sport, période mta3 dates wala blassa. "
                            + "Zeda tnajjem tchouf les événements à venir."
            ),
            new FaqEntry(
                    Intent.JOIN_EVENT,
                    "How do I join an event?",
                    "You must be signed in to join an event. It must not be cancelled or already past, "
                            + "you must not already be a participant, and it must have an available place.",
                    "Vous devez être connecté pour rejoindre un événement. Il ne doit être ni annulé ni passé, "
                            + "vous ne devez pas déjà y participer et il doit rester une place disponible.",
                    "Lazem tkoun connecté bech tel7a9 event. El event ma ykounch annulé wala fet, "
                            + "ma tkounch deja participant, w lazm fama blassa fergha."
            ),
            new FaqEntry(
                    Intent.LEAVE_EVENT,
                    "How do I leave an event?",
                    "You can leave an event if you are already one of its participants. "
                            + "The event must not be cancelled or already past.",
                    "Vous pouvez quitter un événement si vous y êtes déjà participant. "
                            + "L'événement ne doit être ni annulé ni déjà passé.",
                    "Tnajjem tokhrej men event kenek deja participant fih. "
                            + "El event ma ykounch annulé wala fet."
            ),
            new FaqEntry(
                    Intent.EDIT_EVENT,
                    "Who can edit an event?",
                    "Only the event creator can edit that event.",
                    "Seul le créateur de l'événement peut le modifier.",
                    "Ken elli 3amel el event ynajjem ybaddlou."
            ),
            new FaqEntry(
                    Intent.CANCEL_EVENT,
                    "Who can cancel an event?",
                    "Only the event creator can cancel the event. Participants can receive a cancellation notification.",
                    "Seul le créateur peut annuler l'événement. Les participants peuvent recevoir une notification d'annulation.",
                    "Ken elli 3amel el event ynajjem yalghih. Les participants ynajjmou yjiwhom notification."
            ),
            new FaqEntry(
                    Intent.DELETE_EVENT,
                    "Can I delete an event?",
                    "Only the event creator can delete an event. Deletion is blocked if the event has messages "
                            + "or notifications. Cancelling the event is the alternative in that situation.",
                    "Seul le créateur peut supprimer un événement. La suppression est bloquée si l'événement "
                            + "contient des messages ou des notifications. Dans ce cas, vous pouvez l'annuler.",
                    "Ken elli 3amel el event ynajjem yfas5ou. Ama ken fih messages wala notifications, "
                            + "el suppression tetmana3. Fi halet hedhi tnajjem talghih."
            ),
            new FaqEntry(
                    Intent.FULL_EVENT,
                    "What happens when an event is full?",
                    "When an event reaches its maximum participant capacity, its status becomes COMPLET. "
                            + "If a participant leaves and a place becomes available, its status returns to OUVERT.",
                    "Quand un événement atteint sa capacité maximale, son statut devient COMPLET. "
                            + "Si un participant quitte l'événement et qu'une place se libère, son statut redevient OUVERT.",
                    "Ki el event yousel lel max participants, status ywali COMPLET. "
                            + "Ken participant yokhrej w tet7al blassa, status yarja3 OUVERT."
            ),
            new FaqEntry(
                    Intent.MESSAGES,
                    "How does event messaging work?",
                    "Event messages are available to the event creator and its participants. "
                            + "Other users cannot send or read messages for that event.",
                    "Les messages d'un événement sont accessibles à son créateur et à ses participants. "
                            + "Les autres utilisateurs ne peuvent ni envoyer ni lire ces messages.",
                    "Messages mta3 event mawjoudin lel creator w participants bark. "
                            + "Les autres utilisateurs ma ynajjmouch yab3thou wala ya9raw messages mta3 el event."
            ),
            new FaqEntry(
                    Intent.NOTIFICATIONS,
                    "How do notifications work?",
                    "iSport provides notifications for relevant event activity and new messages. "
                            + "You can view your notifications and mark individual notifications or all notifications as read.",
                    "iSport envoie des notifications pour certaines activités liées aux événements et pour les nouveaux messages. "
                            + "Vous pouvez consulter vos notifications et les marquer individuellement ou toutes comme lues.",
                    "iSport yab3ath notifications 3la baadh activités mta3 events w messages jdod. "
                            + "Tnajjem tchouf notifications mteek w taamelhom mark as read."
            ),
            new FaqEntry(
                    Intent.STATISTICS,
                    "Where can I see my activity statistics?",
                    "Your account statistics include events you created, events you joined, upcoming events you joined "
                            + "and completed events you joined.",
                    "Les statistiques de votre compte comprennent les événements créés, les événements rejoints, "
                            + "les événements à venir auxquels vous participez et les événements terminés auxquels vous avez participé.",
                    "Statistiques mteek fihom events elli 3malthom, elli 7a9alt fihom, "
                            + "les événements à venir w les événements terminés elli شاركت fihom."
            )
    );

    public List<FaqEntry> getEntries() {
        return entries;
    }

    public FaqEntry find(Intent intent) {
        return entries.stream()
                .filter(entry -> entry.intent() == intent)
                .findFirst()
                .orElse(null);
    }

    public String buildContext() {
        StringBuilder context = new StringBuilder();
        for (FaqEntry entry : entries) {
            context.append("Question: ").append(entry.question())
                    .append("\nAnswer: ").append(entry.english())
                    .append("\n\n");
        }
        return context.toString();
    }
}
