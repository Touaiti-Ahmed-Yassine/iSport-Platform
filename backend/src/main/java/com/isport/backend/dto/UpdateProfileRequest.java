
package com.isport.backend.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record UpdateProfileRequest(

        @NotBlank(message = "Le login est obligatoire.")
        @Size(min = 3, max = 50,
                message = "Le login doit contenir entre 3 et 50 caractères.")
        String login,

        @NotBlank(message = "L'email est obligatoire.")
        @Email(message = "Email invalide.")
        String email,

        @Size(max = 30, message = "Le téléphone ne doit pas dépasser 30 caractères.")
        String telephone,

        @Size(max = 100, message = "La ville ne doit pas dépasser 100 caractères.")
        String ville
) {
}
