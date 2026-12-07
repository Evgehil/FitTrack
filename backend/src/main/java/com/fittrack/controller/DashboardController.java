package com.fittrack.controller;

import com.fittrack.dto.DashboardData;
import com.fittrack.service.AccountService;
import com.fittrack.service.MealService;
import com.fittrack.service.WorkoutService;

import java.time.LocalDate;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/dashboard")
class DashboardController {
    private final AccountService accounts;
    private final MealService meals;
    private final WorkoutService workouts;

    DashboardController(AccountService accounts, MealService meals, WorkoutService workouts) {
        this.accounts = accounts;
        this.meals = meals;
        this.workouts = workouts;
    }

    @GetMapping
    @Transactional(readOnly = true, isolation = Isolation.REPEATABLE_READ)
    DashboardData dashboard(@AuthenticationPrincipal Jwt token,
            @RequestParam("date") @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
        long ownerId = AccountService.accountId(token);
        var profile = accounts.profile(ownerId);
        return new DashboardData(date, meals.day(ownerId, date).total(), profile.target(), profile.estimatedEnergyCalories(),
                meals.recent(ownerId), workouts.recent(ownerId));
    }
}
