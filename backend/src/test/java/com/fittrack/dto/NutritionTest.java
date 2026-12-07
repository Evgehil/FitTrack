package com.fittrack.dto;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class NutritionTest {
    @Test
    void scalesValuesPerHundredGramsAndAddsPortions() {
        Nutrition apples = new Nutrition(52, 0.3, 0.2, 14).multiply(1.5);
        Nutrition oats = new Nutrition(380, 13, 8, 68).multiply(0.35);

        assertThat(Nutrition.ZERO.add(apples).add(oats).rounded())
                .isEqualTo(new Nutrition(211, 5, 3.1, 44.8));
    }
}
