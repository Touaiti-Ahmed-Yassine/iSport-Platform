package com.isport.backend.dto.faq;

import java.util.List;

public record FaqChatResponse(
        String answer,
        List<String> suggestions,
        String source
) {
}
