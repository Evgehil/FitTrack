package com.fittrack.controller;

import com.fittrack.dto.MealData;
import com.fittrack.service.AccountService;
import com.fittrack.service.MealService;

import jakarta.validation.Valid;
import java.time.LocalDate;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/meals")
class MealController {
    private final MealService meals;

    MealController(MealService meals) {
        this.meals = meals;
    }

    @GetMapping
    MealData.Day day(@AuthenticationPrincipal Jwt token,
            @RequestParam("date") @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
        return meals.day(AccountService.accountId(token), date);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    MealData.View add(@AuthenticationPrincipal Jwt token, @Valid @RequestBody MealData.Input input) {
        return meals.add(AccountService.accountId(token), input);
    }
}
