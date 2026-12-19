package com.isport.backend.dto.event;

import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Ligne de résultat de recherche (US-14 à US-18).
 * On ne renvoie pas l'entité Event : son champ creator est l'entité User complète,
 * dont le hachage du mot de passe partirait dans le JSON.
 */
public record EventSummaryResponse(
        Long id,
        String titre,
        String description,
        SportSummary sport,
        LocalDate date,
        LocalTime heure,
        Integer dureeMinutes,
        String lieu,
        Double latitude,
        Double longitude,
        int maxParticipants,
        EventStatus status,
        CreatorSummary creator
) {

    public record SportSummary(Long id, String name) {
    }

    public record CreatorSummary(Long id, String login) {
    }

    public static EventSummaryResponse from(Event event) {
        SportSummary sport = event.getSport() == null
                ? null
                : new SportSummary(event.getSport().getId(), event.getSport().getName());

        CreatorSummary creator = event.getCreator() == null
                ? null
                : new CreatorSummary(event.getCreator().getId(), event.getCreator().getLogin());

        return new EventSummaryResponse(
                event.getId(),
                event.getTitre(),
                event.getDescription(),
                sport,
                event.getDate(),
                event.getHeure(),
                event.getDureeMinutes(),
                event.getLieu(),
                event.getLatitude(),
                event.getLongitude(),
                event.getMaxParticipants(),
                event.getStatus(),
                creator
        );
    }
}
