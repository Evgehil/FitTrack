package com.fittrack.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;
import java.time.LocalDateTime;
import java.util.List;

public final class WorkoutData {
    private WorkoutData() {
    }

    public record EntryInput(@NotNull @Positive Long exerciseId,
            @NotNull @Min(1) @Max(100) Integer sets,
            @NotNull @Min(1) @Max(1000) Integer reps,
            @NotNull @DecimalMin("0") @DecimalMax("1000") Double weightKg) {
    }

    public record Input(@NotNull LocalDateTime performedAt,
            @NotEmpty @Size(max = 50) List<@NotNull @Valid EntryInput> entries) {
    }

    public record Entry(String exerciseName, int sets, int reps, double weightKg) {
    }

    public record View(long id, LocalDateTime performedAt, List<Entry> entries) {
    }
}
