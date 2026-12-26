package com.isport.backend.dto.faq;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.util.List;

public record FaqChatRequest(

        @NotBlank(message = "La question est obligatoire.")
        @Size(max = 1000, message = "La question ne doit pas dépasser 1000 caractères.")
        String question,

        @Valid
        @Size(max = 12, message = "L'historique est trop long.")
        List<HistoryMessage> history

) {
    public FaqChatRequest {
        history = history == null ? List.of() : List.copyOf(history);
    }

    public record HistoryMessage(
            @NotBlank String role,
            @NotBlank @Size(max = 1000) String content
    ) {
    }
}
