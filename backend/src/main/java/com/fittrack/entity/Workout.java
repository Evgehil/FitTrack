package com.fittrack.entity;

import com.fittrack.dto.WorkoutData;

import jakarta.persistence.CollectionTable;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OrderColumn;
import jakarta.persistence.Table;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "workouts")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Workout {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long ownerId;
    private LocalDateTime performedAt;

    @ElementCollection
    @CollectionTable(name = "workout_entries", joinColumns = @JoinColumn(name = "workout_id"))
    @OrderColumn(name = "position", nullable = false)
    private List<WorkoutEntry> entries = new ArrayList<>();

    public Workout(long ownerId, LocalDateTime performedAt, List<WorkoutEntry> entries) {
        this.ownerId = ownerId;
        this.performedAt = performedAt;
        this.entries.addAll(entries);
    }

    public WorkoutData.View view() {
        return new WorkoutData.View(id, performedAt, entries.stream().map(WorkoutEntry::view).toList());
    }
}
