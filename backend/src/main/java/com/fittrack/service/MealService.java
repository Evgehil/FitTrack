package com.fittrack.service;

import com.fittrack.dto.MealData;
import com.fittrack.dto.Nutrition;
import com.fittrack.entity.Meal;
import com.fittrack.entity.MealItem;
import com.fittrack.repository.MealRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class MealService {
    private final MealRepository meals;
    private final CatalogService catalog;

    MealService(MealRepository meals, CatalogService catalog) {
        this.meals = meals;
        this.catalog = catalog;
    }

    public MealData.Day day(long ownerId, LocalDate date) {
        List<Meal> records = meals.findAllByOwnerIdAndMealDateOrderByIdDesc(ownerId, date);
        Nutrition total = records.stream().map(Meal::total).reduce(Nutrition.ZERO, Nutrition::add);
        return new MealData.Day(date, records.stream().map(Meal::view).toList(), total.rounded());
    }

    public List<MealData.View> recent(long ownerId) {
        return meals.findTop3ByOwnerIdOrderByMealDateDescIdDesc(ownerId).stream().map(Meal::view).toList();
    }

    @Transactional
    public MealData.View add(long ownerId, MealData.Input input) {
        var ids = input.items().stream().map(MealData.Portion::productId).collect(Collectors.toSet());
        var products = catalog.visibleFoods(ownerId, ids);
        var items = input.items().stream()
                .map(item -> new MealItem(products.get(item.productId()), item.grams()))
                .toList();
        return meals.save(new Meal(ownerId, input, items)).view();
    }
}
