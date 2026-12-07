package com.fittrack.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;

public final class MealData {
    private MealData() {
    }

    public enum Type {
        BREAKFAST, LUNCH, DINNER, SNACK
    }

    public record Portion(@NotNull @Positive Long productId,
            @NotNull @DecimalMin("1") @DecimalMax("10000") Double grams) {
    }

    public record Input(@NotNull LocalDate date, @NotNull Type type,
            @NotEmpty @Size(max = 50) List<@NotNull @Valid Portion> items) {
    }

    public record Item(String productName, double grams, Nutrition nutrition) {
    }

    public record View(long id, LocalDate date, Type type, List<Item> items, Nutrition total) {
    }

    public record Day(LocalDate date, List<View> meals, Nutrition total) {
    }
}
