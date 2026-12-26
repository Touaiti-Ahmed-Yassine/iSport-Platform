
package com.isport.backend.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Map;

@Service
public class OllamaFaqService {

    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;
    private final String ollamaUrl;
    private final String model;

    public OllamaFaqService(
            @Value("${faq.ollama.url:http://localhost:11434}") String ollamaUrl,
            @Value("${faq.ollama.model:qwen2.5:3b}") String model
    ) {
        this.objectMapper = new ObjectMapper();
        this.ollamaUrl = ollamaUrl.replaceAll("/+$", "");
        this.model = model;

        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(5))
                .build();
    }

    public String generateAnswer(String question, String knowledgeContext) {
        try {
            String prompt = """
                    You are the official FAQ assistant for iSport.

                    Answer using ONLY the verified information below.
                    Never invent features, procedures, fees, or requirements.
                    If the information is insufficient, say so clearly.
                    Reply in the same language as the user's question.
                    Keep the answer short and direct.

                    VERIFIED INFORMATION:
                    %s

                    QUESTION:
                    %s

                    ANSWER:
                    """.formatted(knowledgeContext, question);

            Map<String, Object> requestBody = Map.of(
                    "model", model,
                    "prompt", prompt,
                    "stream", false,
                    "keep_alive", "30m",
                    "options", Map.of(
                            "temperature", 0.0,
                            "num_predict", 120
                    )
            );

            String jsonBody = objectMapper.writeValueAsString(requestBody);

            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(ollamaUrl + "/api/generate"))
                    .timeout(Duration.ofSeconds(90))
                    .header("Content-Type", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofString(jsonBody))
                    .build();

            HttpResponse<String> response = httpClient.send(
                    request,
                    HttpResponse.BodyHandlers.ofString()
            );

            if (response.statusCode() != 200) {
                throw new IllegalStateException(
                        "Ollama returned HTTP status " + response.statusCode()
                );
            }

            JsonNode responseJson = objectMapper.readTree(response.body());
            String answer = responseJson.path("response").asText("").trim();

            if (answer.isBlank()) {
                throw new IllegalStateException(
                        "Ollama returned an empty answer. Raw response: "
                                + response.body()
                );
            }

            return answer;

        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();

            throw new IllegalStateException(
                    "The Ollama request was interrupted.",
                    exception
            );

        } catch (Exception exception) {
            throw new IllegalStateException(
                    "Unable to generate an FAQ answer with Ollama.",
                    exception
            );
        }
    }
}
