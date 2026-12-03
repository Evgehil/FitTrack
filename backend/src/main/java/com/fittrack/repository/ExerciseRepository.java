package com.fittrack.repository;

import com.fittrack.dto.CatalogData;
import com.fittrack.entity.Exercise;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ExerciseRepository extends JpaRepository<Exercise, Long> {
    List<Exercise> findAllByOrderByNameAsc();

    List<Exercise> findAllByMuscleGroupOrderByNameAsc(CatalogData.MuscleGroup muscleGroup);
}
