
package com.isport.backend.service;

import com.isport.backend.dto.AuthResponse;
import com.isport.backend.dto.ChangePasswordRequest;
import com.isport.backend.dto.LoginRequest;
import com.isport.backend.dto.RegisterRequest;
import com.isport.backend.dto.UpdateProfileRequest;
import com.isport.backend.dto.UserResponse;
import com.isport.backend.entity.Role;
import com.isport.backend.entity.User;
import com.isport.backend.exception.AuthException;
import com.isport.backend.repository.UserRepository;
import com.isport.backend.security.JwtService;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
public class AuthService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;

    public AuthService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService
    ) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
    }

    public UserResponse register(RegisterRequest request) {
        if (!request.password().equals(request.confirmPassword())) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Les mots de passe ne correspondent pas.");
        }

        String email = request.email().trim().toLowerCase();
        String login = request.login().trim();

        if (userRepository.existsByEmail(email)) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "Cet email est déjà utilisé.");
        }

        if (userRepository.existsByLogin(login)) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "Ce login est déjà utilisé.");
        }

        User user = new User();
        user.setLogin(login);
        user.setEmail(email);
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setRole(Role.USER);

        User saved = userRepository.save(user);
        return toUserResponse(saved);
    }

    public AuthResponse login(LoginRequest request) {
        User user = userRepository.findByEmail(
                        request.email().trim().toLowerCase())
                .filter(u -> passwordEncoder.matches(
                        request.password(), u.getPassword()))
                .orElseThrow(() -> new AuthException(
                        HttpStatus.UNAUTHORIZED,
                        "Email ou mot de passe incorrect."));

        if (!user.isActive()) {
            throw new AuthException(
                    HttpStatus.FORBIDDEN,
                    "Ce compte a été désactivé."
            );
        }

        String token = jwtService.generateToken(user.getEmail());

        return new AuthResponse(
                user.getId(),
                user.getLogin(),
                user.getEmail(),
                token,
                "Bearer",
                user.getRole() != null ? user.getRole().name() : Role.USER.name()
        );
    }

    public UserResponse getCurrentUser(String email) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new AuthException(
                        HttpStatus.UNAUTHORIZED,
                        "Utilisateur introuvable."
                ));

        return toUserResponse(user);
    }

    public AuthResponse updateCurrentUser(
            String currentEmail,
            UpdateProfileRequest request
    ) {
        User user = findUser(currentEmail);

        String login = request.login().trim();
        String email = request.email().trim().toLowerCase();

        if (userRepository.existsByLoginAndIdNot(login, user.getId())) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "Ce login est déjà utilisé.");
        }

        if (userRepository.existsByEmailAndIdNot(email, user.getId())) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "Cet email est déjà utilisé.");
        }

        user.setLogin(login);
        user.setEmail(email);
        user.setTelephone(request.telephone());
        user.setVille(request.ville());

        User updated = userRepository.save(user);
        return createAuthResponse(updated);
    }

    public void changePassword(String email, ChangePasswordRequest request) {
        User user = findUser(email);

        if (!passwordEncoder.matches(request.currentPassword(), user.getPassword())) {
            throw new AuthException(HttpStatus.UNAUTHORIZED,
                    "Mot de passe actuel incorrect.");
        }

        String newPassword = request.newPassword();

        if (!newPassword.equals(request.confirmNewPassword())) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Les nouveaux mots de passe ne correspondent pas.");
        }

        if (newPassword.length() < 8 || newPassword.length() > 100
                || !newPassword.matches(".*[A-Z].*")
                || !newPassword.matches(".*[a-z].*")
                || !newPassword.matches(".*\\d.*")) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Le mot de passe doit contenir au moins 8 caractères, une majuscule, une minuscule et un chiffre.");
        }

        if (passwordEncoder.matches(newPassword, user.getPassword())) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Le nouveau mot de passe doit être différent de l'ancien.");
        }

        user.setPassword(passwordEncoder.encode(newPassword));
        userRepository.save(user);
    }

    private User findUser(String email) {
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new AuthException(
                        HttpStatus.NOT_FOUND,
                        "Utilisateur introuvable."
                ));
    }

    private AuthResponse createAuthResponse(User user) {
        String token = jwtService.generateToken(user.getEmail());

        return new AuthResponse(
                user.getId(),
                user.getLogin(),
                user.getEmail(),
                token,
                "Bearer",
                user.getRole() != null ? user.getRole().name() : Role.USER.name()
        );
    }

    private UserResponse toUserResponse(User user) {
        return new UserResponse(
                user.getId(),
                user.getLogin(),
                user.getEmail(),
                user.getTelephone(),
                user.getVille(),
                user.getRole() != null ? user.getRole().name() : Role.USER.name(),
                user.isActive()
        );
    }
}
