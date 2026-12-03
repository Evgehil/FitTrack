package com.fittrack.entity;

import com.fittrack.dto.MealData;
import com.fittrack.dto.Nutrition;

import jakarta.persistence.CollectionTable;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OrderColumn;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "meals")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Meal {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long ownerId;
    private LocalDate mealDate;

    @Enumerated(EnumType.STRING)
    private MealData.Type mealType;

    @ElementCollection
    @CollectionTable(name = "meal_items", joinColumns = @JoinColumn(name = "meal_id"))
    @OrderColumn(name = "position", nullable = false)
    private List<MealItem> items = new ArrayList<>();

    public Meal(long ownerId, MealData.Input input, List<MealItem> items) {
        this.ownerId = ownerId;
        mealDate = input.date();
        mealType = input.type();
        this.items.addAll(items);
    }

    public Nutrition total() {
        return items.stream().map(MealItem::nutrition).reduce(Nutrition.ZERO, Nutrition::add);
    }

    public MealData.View view() {
        return new MealData.View(id, mealDate, mealType, items.stream().map(MealItem::view).toList(), total().rounded());
    }
}
