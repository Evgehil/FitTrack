package com.fittrack.service;

import com.fittrack.dto.CatalogData;
import com.fittrack.entity.Exercise;
import com.fittrack.entity.Food;
import com.fittrack.exception.ApiProblem;
import com.fittrack.repository.ExerciseRepository;
import com.fittrack.repository.FoodRepository;

import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class CatalogService {
    private final FoodRepository foods;
    private final ExerciseRepository exercises;

    CatalogService(FoodRepository foods, ExerciseRepository exercises) {
        this.foods = foods;
        this.exercises = exercises;
    }

    public List<CatalogData.Product> foods(long ownerId, String search) {
        String query = search.strip().toLowerCase(Locale.ROOT);
        return foods.findVisible(ownerId).stream()
                .filter(food -> food.getName().toLowerCase(Locale.ROOT).contains(query))
                .map(Food::view)
                .toList();
    }

    public Map<Long, CatalogData.Product> visibleFoods(long ownerId, Set<Long> ids) {
        var result = foods.findVisible(ownerId, ids).stream().map(Food::view)
                .collect(Collectors.toMap(CatalogData.Product::id, Function.identity()));
        if (result.size() != ids.size()) {
            throw ApiProblem.notFound("Один из выбранных продуктов недоступен.");
        }
        return result;
    }

    public List<CatalogData.Product> commonFoods() {
        return foods.findAllByOwnerIdIsNullOrderByNameAscIdAsc().stream().map(Food::view).toList();
    }

    @Transactional
    public CatalogData.Product addFood(Long ownerId, CatalogData.FoodInput input) {
        return foods.save(new Food(ownerId, input)).view();
    }

    @Transactional
    public CatalogData.Product updateFood(long id, CatalogData.FoodInput input) {
        Food food = findCommonFood(id);
        food.update(input);
        return food.view();
    }

    @Transactional
    public void deleteFood(long id) {
        foods.delete(findCommonFood(id));
    }

    public List<CatalogData.ExerciseView> exercises(CatalogData.MuscleGroup group) {
        List<Exercise> selection = group == null
                ? exercises.findAllByOrderByNameAsc()
                : exercises.findAllByMuscleGroupOrderByNameAsc(group);
        return selection.stream().map(Exercise::view).toList();
    }

    public Map<Long, CatalogData.ExerciseView> exercisesById(Set<Long> ids) {
        var result = exercises.findAllById(ids).stream().map(Exercise::view)
                .collect(Collectors.toMap(CatalogData.ExerciseView::id, Function.identity()));
        if (result.size() != ids.size()) {
            throw ApiProblem.notFound("Одно из выбранных упражнений недоступно.");
        }
        return result;
    }

    @Transactional
    public CatalogData.ExerciseView addExercise(CatalogData.ExerciseInput input) {
        return exercises.save(new Exercise(input)).view();
    }

    @Transactional
    public CatalogData.ExerciseView updateExercise(long id, CatalogData.ExerciseInput input) {
        Exercise exercise = findExercise(id);
        exercise.update(input);
        return exercise.view();
    }

    @Transactional
    public void deleteExercise(long id) {
        exercises.delete(findExercise(id));
    }

    private Food findCommonFood(long id) {
        return foods.findByIdAndOwnerIdIsNull(id)
                .orElseThrow(() -> ApiProblem.notFound("Продукт в общем каталоге не найден."));
    }

    private Exercise findExercise(long id) {
        return exercises.findById(id).orElseThrow(() -> ApiProblem.notFound("Упражнение не найдено."));
    }
}
