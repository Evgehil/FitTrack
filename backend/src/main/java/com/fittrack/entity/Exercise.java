package com.fittrack.entity;

import com.fittrack.dto.CatalogData;

import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "exercises")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Exercise {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String name;

    @Enumerated(EnumType.STRING)
    private CatalogData.MuscleGroup muscleGroup;

    public Exercise(CatalogData.ExerciseInput input) {
        update(input);
    }

    public void update(CatalogData.ExerciseInput input) {
        name = input.name().strip();
        muscleGroup = input.muscleGroup();
    }

    public CatalogData.ExerciseView view() {
        return new CatalogData.ExerciseView(id, name, muscleGroup);
    }
}
