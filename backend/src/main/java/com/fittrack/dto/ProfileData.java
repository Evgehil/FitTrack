package com.fittrack.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class ProfileData {
    private ProfileData() {
    }

    public enum Sex {
        FEMALE(-161), MALE(5);

        private final int offset;

        Sex(int offset) {
            this.offset = offset;
        }

        public int offset() {
            return offset;
        }
    }

    public enum Activity {
        SEDENTARY(1.2), LIGHT(1.375), MODERATE(1.55), HIGH(1.725), VERY_HIGH(1.9);

        private final double factor;

        Activity(double factor) {
            this.factor = factor;
        }

        public double factor() {
            return factor;
        }
    }

    public enum EnergyActivity {
        INACTIVE, LOW_ACTIVE, ACTIVE, VERY_ACTIVE
    }

    public enum Goal {
        LOSE(-300), MAINTAIN(0), GAIN(300);

        private final int adjustment;

        Goal(int adjustment) {
            this.adjustment = adjustment;
        }

        public int adjustment() {
            return adjustment;
        }
    }

    public record Update(
            @NotBlank @Size(max = 80) String name,
            @NotNull @Min(1) @Max(100) Integer age,
            @DecimalMin("45") @DecimalMax("250") Double heightCm,
            @DecimalMin("3") @DecimalMax("350") Double weightKg,
            Sex sex,
            Activity activity,
            Goal goal,
            EnergyActivity energyActivity) {
    }

    public record View(
            String email, String name, String role, Integer age, Double heightCm, Double weightKg,
            Sex sex, Activity activity, Goal goal, Nutrition target, EnergyActivity energyActivity,
            Integer estimatedEnergyCalories) {
    }
}
