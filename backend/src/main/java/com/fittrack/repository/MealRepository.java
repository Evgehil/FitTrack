package com.fittrack.repository;

import com.fittrack.entity.Meal;

import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MealRepository extends JpaRepository<Meal, Long> {
    List<Meal> findAllByOwnerIdAndMealDateOrderByIdDesc(long ownerId, LocalDate mealDate);

    List<Meal> findTop3ByOwnerIdOrderByMealDateDescIdDesc(long ownerId);
}
