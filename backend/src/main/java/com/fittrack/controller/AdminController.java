package com.fittrack.controller;

import com.fittrack.dto.CatalogData;
import com.fittrack.service.CatalogService;

import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin")
class AdminController {
    private final CatalogService catalog;

    AdminController(CatalogService catalog) {
        this.catalog = catalog;
    }

    @GetMapping("/foods")
    List<CatalogData.Product> foods() {
        return catalog.commonFoods();
    }

    @PostMapping("/foods")
    @ResponseStatus(HttpStatus.CREATED)
    CatalogData.Product addFood(@Valid @RequestBody CatalogData.FoodInput input) {
        return catalog.addFood(null, input);
    }

    @PutMapping("/foods/{id}")
    CatalogData.Product updateFood(@PathVariable("id") long id, @Valid @RequestBody CatalogData.FoodInput input) {
        return catalog.updateFood(id, input);
    }

    @DeleteMapping("/foods/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void deleteFood(@PathVariable("id") long id) {
        catalog.deleteFood(id);
    }

    @GetMapping("/exercises")
    List<CatalogData.ExerciseView> exercises() {
        return catalog.exercises(null);
    }

    @PostMapping("/exercises")
    @ResponseStatus(HttpStatus.CREATED)
    CatalogData.ExerciseView addExercise(@Valid @RequestBody CatalogData.ExerciseInput input) {
        return catalog.addExercise(input);
    }

    @PutMapping("/exercises/{id}")
    CatalogData.ExerciseView updateExercise(@PathVariable("id") long id, @Valid @RequestBody CatalogData.ExerciseInput input) {
        return catalog.updateExercise(id, input);
    }

    @DeleteMapping("/exercises/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void deleteExercise(@PathVariable("id") long id) {
        catalog.deleteExercise(id);
    }
}
