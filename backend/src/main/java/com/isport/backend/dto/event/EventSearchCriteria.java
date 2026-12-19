package com.isport.backend.dto.event;

import java.time.LocalDate;

/**
 * US-14 / US-15 / US-16 : filtres de recherche d'événements.
 * Tous les champs sont facultatifs ; un champ null n'est pas filtré.
 *
 * @param sportId  US-14 : identifiant du sport (table sports)
 * @param dateFrom US-15 : première date incluse (AAAA-MM-JJ)
 * @param dateTo   US-15 : dernière date incluse (AAAA-MM-JJ) ; dateFrom = dateTo pour une date exacte
 * @param lieu     US-16 : texte cherché dans Event.lieu (partiel, sans casse ni accents)
 */
public record EventSearchCriteria(
        Long sportId,
        LocalDate dateFrom,
        LocalDate dateTo,
        String lieu
) {
}
