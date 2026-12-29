
package com.isport.backend.controller;

import com.isport.backend.dto.AdminDashboardResponse;
import com.isport.backend.dto.UpdateUserRoleRequest;
import com.isport.backend.dto.UpdateUserStatusRequest;
import com.isport.backend.dto.UserResponse;
import com.isport.backend.service.AdminService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private final AdminService adminService;

    public AdminController(AdminService adminService) {
        this.adminService = adminService;
    }

    @GetMapping("/dashboard")
    public AdminDashboardResponse getDashboardStatistics() {
        return adminService.getDashboardStatistics();
    }

    @GetMapping("/users")
    public List<UserResponse> getAllUsers() {
        return adminService.getAllUsers();
    }

    @PutMapping("/users/{id}/role")
    public UserResponse updateUserRole(
            @PathVariable Long id,
            @Valid @RequestBody UpdateUserRoleRequest request,
            Authentication authentication
    ) {
        UserResponse currentAdmin = adminService.getUserByEmail(
                authentication.getName()
        );

        if (currentAdmin.id().equals(id)
                && request.role().name().equals("USER")) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "You cannot remove your own administrator role"
            );
        }

        return adminService.updateUserRole(id, request);
    }

    @PatchMapping("/users/{id}/status")
    public UserResponse updateUserStatus(
            @PathVariable Long id,
            @Valid @RequestBody UpdateUserStatusRequest request,
            Authentication authentication
    ) {
        UserResponse currentAdmin = adminService.getUserByEmail(
                authentication.getName()
        );

        if (currentAdmin.id().equals(id) && Boolean.FALSE.equals(request.active())) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "You cannot deactivate your own administrator account"
            );
        }

        return adminService.updateUserStatus(id, request);
    }
}
