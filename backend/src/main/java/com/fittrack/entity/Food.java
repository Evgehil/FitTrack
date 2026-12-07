package com.fittrack.entity;

import com.fittrack.dto.CatalogData;
import com.fittrack.dto.Nutrition;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "foods")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Food {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long ownerId;
    private String name;
    private double calories;
    private double protein;
    private double fat;
    private double carbs;

    public Food(Long ownerId, CatalogData.FoodInput input) {
        this.ownerId = ownerId;
        update(input);
    }

    public void update(CatalogData.FoodInput input) {
        name = input.name().strip();
        calories = input.calories();
        protein = input.protein();
        fat = input.fat();
        carbs = input.carbs();
    }

    public CatalogData.Product view() {
        return new CatalogData.Product(id, name, new Nutrition(calories, protein, fat, carbs), ownerId != null);
    }
}
