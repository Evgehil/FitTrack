package com.fittrack.service;

import com.fittrack.dto.Nutrition;
import com.fittrack.dto.ProfileData;

import org.springframework.stereotype.Component;

@Component
class TargetCalculator {
    Nutrition calculate(double weightKg, double heightCm, int age, ProfileData.Sex sex,
            ProfileData.Activity activity, ProfileData.Goal goal) {
        double basalRate = 10 * weightKg + 6.25 * heightCm - 5 * age + sex.offset();
        double calories = Math.max(1200, Math.round(basalRate * activity.factor() + goal.adjustment()));
        return new Nutrition(calories, calories * 0.30 / 4, calories * 0.25 / 9, calories * 0.45 / 4).rounded();
    }
}
