package com.fittrack.controller;

import com.fittrack.dto.CatalogData;
import com.fittrack.service.AccountService;
import com.fittrack.service.CatalogService;

import jakarta.validation.Valid;
import java.util.List;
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
@RequestMapping("/api")
class CatalogController {
    private final CatalogService catalog;

    CatalogController(CatalogService catalog) {
        this.catalog = catalog;
    }

    @GetMapping("/foods")
    List<CatalogData.Product> foods(@AuthenticationPrincipal Jwt token,
            @RequestParam(name = "search", defaultValue = "") String search) {
        return catalog.foods(AccountService.accountId(token), search);
    }

    @PostMapping("/foods")
    @ResponseStatus(HttpStatus.CREATED)
    CatalogData.Product addFood(@AuthenticationPrincipal Jwt token, @Valid @RequestBody CatalogData.FoodInput input) {
        return catalog.addFood(AccountService.accountId(token), input);
    }

    @GetMapping("/exercises")
    List<CatalogData.ExerciseView> exercises(
            @RequestParam(name = "muscleGroup", required = false) CatalogData.MuscleGroup muscleGroup) {
        return catalog.exercises(muscleGroup);
    }
}
