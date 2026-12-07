package com.fittrack.dto;

import java.time.LocalDate;
import java.util.List;

public record DashboardData(LocalDate date, Nutrition consumed, Nutrition target, Integer estimatedEnergyCalories,
        List<MealData.View> recentMeals, List<WorkoutData.View> recentWorkouts) {
}
