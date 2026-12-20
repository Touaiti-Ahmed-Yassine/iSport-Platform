package com.isport.backend.repository;

import com.isport.backend.dto.event.EventSearchCriteria;
import com.isport.backend.entity.Event;
import com.isport.backend.entity.EventStatus;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import org.springframework.data.jpa.domain.Specification;

import java.text.Normalizer;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/**
 * Construit la requête de recherche d'événements (US-14, US-15, US-16).
 */
public final class EventSpecifications {

    // Caractères accentués remplacés côté SQL par la fonction PostgreSQL translate()
    // (native, aucune extension requise). Les deux chaînes ont la même longueur.
    static final String ACCENTED = "àáâãäåçèéêëìíîïñòóôõöùúûüýÿ";
    static final String PLAIN = "aaaaaaceeeeiiiinooooouuuuyy";

    private EventSpecifications() {
    }

    /**
     * Événements ouverts et pas encore commencés, filtrés selon les critères fournis.
     *
     * @param today date courante (passée en paramètre pour faciliter les tests)
     * @param now   heure courante
     */
    public static Specification<Event> search(EventSearchCriteria criteria, LocalDate today, LocalTime now) {
        return (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();

            // Règle commune : seulement les matchs ouverts et à venir
            // (même règle que EventRepository.findUpcoming).
            predicates.add(cb.equal(root.get("status"), EventStatus.OUVERT));
            predicates.add(cb.or(
                    cb.greaterThan(root.<LocalDate>get("date"), today),
                    cb.and(
                            cb.equal(root.<LocalDate>get("date"), today),
                            cb.greaterThanOrEqualTo(root.<LocalTime>get("heure"), now)
                    )
            ));

            // US-14 : sport
            if (criteria.sportId() != null) {
                predicates.add(cb.equal(root.get("sport").get("id"), criteria.sportId()));
            }

            // US-15 : intervalle de dates inclusif
            if (criteria.dateFrom() != null) {
                predicates.add(cb.greaterThanOrEqualTo(root.<LocalDate>get("date"), criteria.dateFrom()));
            }
            if (criteria.dateTo() != null) {
                predicates.add(cb.lessThanOrEqualTo(root.<LocalDate>get("date"), criteria.dateTo()));
            }

            // US-16 : lieu, recherche partielle sans casse ni accents
            String lieu = normalize(criteria.lieu());
            if (!lieu.isEmpty()) {
                String pattern = "%" + escapeLike(lieu) + "%";
                predicates.add(cb.like(normalizedLieu(root, cb), pattern, '\\'));
            }

            return cb.and(predicates.toArray(Predicate[]::new));
        };
    }

    private static Expression<String> normalizedLieu(Root<Event> root, CriteriaBuilder cb) {
        return cb.function(
                "translate",
                String.class,
                cb.lower(root.<String>get("lieu")),
                cb.literal(ACCENTED),
                cb.literal(PLAIN)
        );
    }

    /**
     * Même normalisation côté Java pour le texte saisi :
     * minuscules, accents retirés, espaces en trop supprimés.
     */
    static String normalize(String value) {
        if (value == null) {
            return "";
        }
        String noAccents = Normalizer.normalize(value.trim(), Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "");
        return noAccents.toLowerCase(Locale.ROOT).replaceAll("\\s+", " ");
    }

    /** Empêche % et _ saisis par l'utilisateur d'agir comme jokers SQL. */
    static String escapeLike(String value) {
        return value.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }
}
