package com.fittrack.controller;

import com.fittrack.dto.WorkoutData;
import com.fittrack.service.AccountService;
import com.fittrack.service.WorkoutService;

import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/workouts")
class WorkoutController {
    private final WorkoutService workouts;

    WorkoutController(WorkoutService workouts) {
        this.workouts = workouts;
    }

    @GetMapping
    List<WorkoutData.View> history(@AuthenticationPrincipal Jwt token) {
        return workouts.history(AccountService.accountId(token));
    }

    @GetMapping("/{id}")
    WorkoutData.View detail(@AuthenticationPrincipal Jwt token, @PathVariable("id") long id) {
        return workouts.detail(AccountService.accountId(token), id);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    WorkoutData.View add(@AuthenticationPrincipal Jwt token, @Valid @RequestBody WorkoutData.Input input) {
        return workouts.add(AccountService.accountId(token), input);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void delete(@AuthenticationPrincipal Jwt token, @PathVariable("id") long id) {
        workouts.delete(AccountService.accountId(token), id);
    }
}
