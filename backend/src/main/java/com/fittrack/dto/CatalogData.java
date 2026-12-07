package com.fittrack.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class CatalogData {
    private CatalogData() {
    }

    public enum MuscleGroup {
        CHEST, BACK, LEGS, SHOULDERS, ARMS, ABS
    }

    public record FoodInput(
            @NotBlank @Size(max = 100) String name,
            @NotNull @DecimalMin("0") @DecimalMax("900") Double calories,
            @NotNull @DecimalMin("0") @DecimalMax("100") Double protein,
            @NotNull @DecimalMin("0") @DecimalMax("100") Double fat,
            @NotNull @DecimalMin("0") @DecimalMax("100") Double carbs) {
    }

    public record Product(long id, String name, Nutrition per100g, boolean personal) {
    }

    public record ExerciseInput(@NotBlank @Size(max = 100) String name, @NotNull MuscleGroup muscleGroup) {
    }

    public record ExerciseView(long id, String name, MuscleGroup muscleGroup) {
    }
}
