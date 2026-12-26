package com.isport.backend.controller;

import com.isport.backend.dto.faq.FaqChatRequest;
import com.isport.backend.dto.faq.FaqChatResponse;
import com.isport.backend.service.FaqService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/faq")
public class FaqController {

    private final FaqService faqService;

    public FaqController(FaqService faqService) {
        this.faqService = faqService;
    }

    @PostMapping("/chat")
    public ResponseEntity<FaqChatResponse> chat(
            @Valid @RequestBody FaqChatRequest request
    ) {
        return ResponseEntity.ok(
                faqService.chat(request.question(), request.history())
        );
    }
}
