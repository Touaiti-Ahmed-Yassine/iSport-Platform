
package com.isport.backend.dto;

public record UserResponse(
        Long id,
        String login,
        String email,
        String telephone,
        String ville,
        String role,
        boolean active
) {
}
