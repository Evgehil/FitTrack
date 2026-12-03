package com.fittrack.entity;

import com.fittrack.dto.WorkoutData;

import jakarta.persistence.Embeddable;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

@Embeddable
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class WorkoutEntry {
    private String exerciseName;
    private int setCount;
    private int repCount;
    private double weightKg;

    public WorkoutEntry(String exerciseName, WorkoutData.EntryInput input) {
        this.exerciseName = exerciseName;
        setCount = input.sets();
        repCount = input.reps();
        weightKg = input.weightKg();
    }

    WorkoutData.Entry view() {
        return new WorkoutData.Entry(exerciseName, setCount, repCount, weightKg);
    }
}
