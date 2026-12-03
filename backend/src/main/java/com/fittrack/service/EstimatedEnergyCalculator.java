package com.fittrack.service;

import com.fittrack.dto.ProfileData.EnergyActivity;
import com.fittrack.dto.ProfileData.Sex;
import java.util.Map;
import org.springframework.stereotype.Component;

@Component
class EstimatedEnergyCalculator {
    private static final Equation YOUNG_BOYS = new Equation(-716.45, -1.00, 17.82, 15.06);
    private static final Equation YOUNG_GIRLS = new Equation(-69.15, 80.00, 2.65, 54.15);

    private static final Map<EnergyActivity, Equation> BOYS = Map.of(
            EnergyActivity.INACTIVE, new Equation(-447.51, 3.68, 13.01, 13.15),
            EnergyActivity.LOW_ACTIVE, new Equation(19.12, 3.68, 8.62, 20.28),
            EnergyActivity.ACTIVE, new Equation(-388.19, 3.68, 12.66, 20.46),
            EnergyActivity.VERY_ACTIVE, new Equation(-671.75, 3.68, 15.38, 23.25));

    private static final Map<EnergyActivity, Equation> GIRLS = Map.of(
            EnergyActivity.INACTIVE, new Equation(55.59, -22.25, 8.43, 17.07),
            EnergyActivity.LOW_ACTIVE, new Equation(-297.54, -22.25, 12.77, 14.73),
            EnergyActivity.ACTIVE, new Equation(-189.55, -22.25, 11.74, 18.34),
            EnergyActivity.VERY_ACTIVE, new Equation(-709.59, -22.25, 18.22, 14.25));

    Integer calculate(int age, Double heightCm, Double weightKg, Sex sex, EnergyActivity activity) {
        if (heightCm == null || weightKg == null || sex == null || (age >= 3 && activity == null)) {
            return null;
        }

        boolean boy = sex == Sex.MALE;
        Equation equation = age < 3
                ? (boy ? YOUNG_BOYS : YOUNG_GIRLS)
                : (boy ? BOYS : GIRLS).get(activity);
        long calories = Math.round(equation.estimate(age, heightCm, weightKg) + growthEnergy(age, boy));
        return calories > 0 ? Math.toIntExact(calories) : null;
    }

    private int growthEnergy(int age, boolean boy) {
        if (age <= 3) {
            return boy ? 20 : 15;
        }
        if (age <= 8) {
            return 15;
        }
        if (age <= 13) {
            return boy ? 25 : 30;
        }
        return 20;
    }

    private record Equation(double intercept, double ageFactor, double heightFactor, double weightFactor) {
        double estimate(int age, double heightCm, double weightKg) {
            return intercept + ageFactor * age + heightFactor * heightCm + weightFactor * weightKg;
        }
    }
}
