package com.isport.backend.exception;

import com.isport.backend.controller.EventSearchController;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;

/**
 * Renvoie {"message": "..."} pour les erreurs de recherche, comme AuthExceptionHandler.
 * Limité à EventSearchController pour ne pas changer le comportement des autres API.
 */
@RestControllerAdvice(assignableTypes = EventSearchController.class)
public class EventSearchExceptionHandler {

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, String>> handleStatus(ResponseStatusException ex) {
        String message = ex.getReason() != null ? ex.getReason() : "Requête invalide.";
        return ResponseEntity.status(ex.getStatusCode()).body(Map.of("message", message));
    }

    // US-15 : date mal formée (ex. dateFrom=2026-13-45) ou nombre invalide (page=abc).
    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ResponseEntity<Map<String, String>> handleTypeMismatch(MethodArgumentTypeMismatchException ex) {
        String param = ex.getName();
        String message = ("dateFrom".equals(param) || "dateTo".equals(param))
                ? "Date invalide pour « " + param + " » : format attendu AAAA-MM-JJ."
                : "Valeur invalide pour le paramètre « " + param + " ».";
        return ResponseEntity.badRequest().body(Map.of("message", message));
    }
}
