package com.fittrack.service;

import static org.assertj.core.api.Assertions.assertThat;

import com.fittrack.dto.Nutrition;
import com.fittrack.dto.ProfileData.Activity;
import com.fittrack.dto.ProfileData.Goal;
import com.fittrack.dto.ProfileData.Sex;
import org.junit.jupiter.api.Test;

class TargetCalculatorTest {
    private final TargetCalculator calculator = new TargetCalculator();

    @Test
    void calculatesDailyCaloriesAndMacronutrients() {
        assertThat(calculator.calculate(80, 180, 30, Sex.MALE, Activity.MODERATE, Goal.MAINTAIN))
                .isEqualTo(new Nutrition(2759, 206.9, 76.6, 310.4));
    }

    @Test
    void adjustsTheTargetForActivityAndGoal() {
        assertThat(calculator.calculate(65, 165, 35, Sex.FEMALE, Activity.LIGHT, Goal.LOSE).calories())
                .isEqualTo(1550);
        assertThat(calculator.calculate(65, 165, 35, Sex.FEMALE, Activity.HIGH, Goal.GAIN).calories())
                .isEqualTo(2621);
    }

    @Test
    void appliesTheMinimumCaloriesInTheAdultModel() {
        assertThat(calculator.calculate(45, 145, 70, Sex.FEMALE, Activity.SEDENTARY, Goal.LOSE))
                .isEqualTo(new Nutrition(1200, 90, 33.3, 135));
    }
}
