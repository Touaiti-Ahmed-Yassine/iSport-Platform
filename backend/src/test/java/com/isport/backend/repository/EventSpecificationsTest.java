package com.isport.backend.repository;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

/**
 * US-16 : normalisation du texte de recherche par lieu.
 * Le filtrage SQL lui-même (translate + like) se vérifie contre PostgreSQL :
 * voir le guide de test manuel.
 */
class EventSpecificationsTest {

    @Test
    void normalize_ShouldIgnoreCaseAccentsAndExtraSpaces() {
        assertEquals("complexe el menzah", EventSpecifications.normalize("  Complexe   EL Ménzah "));
        assertEquals("rades", EventSpecifications.normalize("RADÈS"));
        assertEquals("ecole", EventSpecifications.normalize("École"));
    }

    @Test
    void normalize_WhenNullOrBlank_ShouldReturnEmpty() {
        assertEquals("", EventSpecifications.normalize(null));
        assertEquals("", EventSpecifications.normalize("   "));
    }

    @Test
    void escapeLike_ShouldNeutralizeSqlWildcards() {
        assertEquals("100\\%", EventSpecifications.escapeLike("100%"));
        assertEquals("terrain\\_2", EventSpecifications.escapeLike("terrain_2"));
    }

    @Test
    void sqlTranslateTables_ShouldHaveSameLength() {
        // translate() remplace caractère par caractère : les deux chaînes doivent être alignées.
        assertEquals(EventSpecifications.ACCENTED.length(), EventSpecifications.PLAIN.length());
    }

    @Test
    void sqlTranslateTables_ShouldMatchJavaNormalization() {
        for (int i = 0; i < EventSpecifications.ACCENTED.length(); i++) {
            String accented = String.valueOf(EventSpecifications.ACCENTED.charAt(i));
            String plain = String.valueOf(EventSpecifications.PLAIN.charAt(i));
            assertEquals(plain, EventSpecifications.normalize(accented),
                    "Différence Java/SQL pour « " + accented + " »");
        }
    }
}
