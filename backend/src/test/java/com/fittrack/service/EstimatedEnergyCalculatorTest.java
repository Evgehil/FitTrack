package com.fittrack.service;

import static org.assertj.core.api.Assertions.assertThat;

import com.fittrack.dto.ProfileData.EnergyActivity;
import com.fittrack.dto.ProfileData.Sex;
import org.junit.jupiter.api.Test;

class EstimatedEnergyCalculatorTest {
    private final EstimatedEnergyCalculator calculator = new EstimatedEnergyCalculator();

    @Test
    void usesTheToddlerEquationWithoutAnActivityLevel() {
        assertThat(calculator.calculate(2, 90.0, 13.0, Sex.MALE, null)).isEqualTo(1101);
        assertThat(calculator.calculate(2, 88.0, 12.0, Sex.FEMALE, null)).isEqualTo(989);
    }

    @Test
    void appliesAgeSexAndActivityToTheEnergyEstimate() {
        assertThat(calculator.calculate(10, 140.0, 35.0, Sex.FEMALE, EnergyActivity.ACTIVE)).isEqualTo(1903);
        assertThat(calculator.calculate(17, 175.0, 65.0, Sex.MALE, EnergyActivity.ACTIVE)).isEqualTo(3240);
    }

    @Test
    void omitsTheEstimateUntilTheRequiredInputsAreAvailable() {
        assertThat(calculator.calculate(10, 140.0, 35.0, Sex.FEMALE, null)).isNull();
        assertThat(calculator.calculate(10, null, 35.0, Sex.FEMALE, EnergyActivity.ACTIVE)).isNull();
    }
}
