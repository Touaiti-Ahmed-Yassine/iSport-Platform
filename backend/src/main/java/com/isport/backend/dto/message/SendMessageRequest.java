package com.isport.backend.dto.message;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record SendMessageRequest(
    @NotBlank(message = "Le message ne peut pas être vide")
    @Size(max = 1000, message = "Le message ne doit pas dépasser 1000 caractères")
    String content
) {
}