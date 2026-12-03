package com.fittrack.entity;

import com.fittrack.dto.CatalogData;
import com.fittrack.dto.MealData;
import com.fittrack.dto.Nutrition;

import jakarta.persistence.Embeddable;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

@Embeddable
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class MealItem {
    private String productName;
    private double grams;
    private double calories;
    private double protein;
    private double fat;
    private double carbs;

    public MealItem(CatalogData.Product product, double grams) {
        this.productName = product.name();
        this.grams = grams;
        var amount = product.per100g().multiply(grams / 100);
        calories = amount.calories();
        protein = amount.protein();
        fat = amount.fat();
        carbs = amount.carbs();
    }

    Nutrition nutrition() {
        return new Nutrition(calories, protein, fat, carbs);
    }

    MealData.Item view() {
        return new MealData.Item(productName, grams, nutrition().rounded());
    }
}
