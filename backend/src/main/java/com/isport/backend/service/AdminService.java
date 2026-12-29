
package com.isport.backend.service;

import com.isport.backend.dto.AdminDashboardResponse;
import com.isport.backend.dto.UpdateUserRoleRequest;
import com.isport.backend.dto.UpdateUserStatusRequest;
import com.isport.backend.dto.UserResponse;
import com.isport.backend.entity.EventStatus;
import com.isport.backend.entity.Role;
import com.isport.backend.entity.User;
import com.isport.backend.repository.EventRepository;
import com.isport.backend.repository.UserRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.util.List;

@Service
@Transactional(readOnly = true)
public class AdminService {

    private final UserRepository userRepository;
    private final EventRepository eventRepository;

    public AdminService(
            UserRepository userRepository,
            EventRepository eventRepository
    ) {
        this.userRepository = userRepository;
        this.eventRepository = eventRepository;
    }

    public AdminDashboardResponse getDashboardStatistics() {
        return new AdminDashboardResponse(
                userRepository.countByRole(Role.USER),
                userRepository.countByRole(Role.ADMIN),
                eventRepository.count(),
                eventRepository.countUpcomingActiveEvents(LocalDate.now()),
                eventRepository.countByStatus(EventStatus.TERMINE),
                eventRepository.countByStatus(EventStatus.ANNULE)
        );
    }

    public List<UserResponse> getAllUsers() {
        return userRepository.findAll()
                .stream()
                .map(this::mapToUserResponse)
                .toList();
    }

    public UserResponse getUserByEmail(String email) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "User not found"
                ));

        return mapToUserResponse(user);
    }

    @Transactional
    public UserResponse updateUserRole(Long userId, UpdateUserRoleRequest request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "User not found"
                ));

        user.setRole(request.role());

        User updatedUser = userRepository.save(user);

        return mapToUserResponse(updatedUser);
    }

    @Transactional
    public UserResponse updateUserStatus(Long userId, UpdateUserStatusRequest request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "User not found"
                ));

        user.setActive(request.active());

        User updatedUser = userRepository.save(user);

        return mapToUserResponse(updatedUser);
    }

    private UserResponse mapToUserResponse(User user) {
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
