package com.fittrack.service;

import com.fittrack.dto.WorkoutData;
import com.fittrack.entity.Workout;
import com.fittrack.entity.WorkoutEntry;
import com.fittrack.exception.ApiProblem;
import com.fittrack.repository.WorkoutRepository;

import java.util.List;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class WorkoutService {
    private final WorkoutRepository workouts;
    private final CatalogService catalog;

    WorkoutService(WorkoutRepository workouts, CatalogService catalog) {
        this.workouts = workouts;
        this.catalog = catalog;
    }

    public List<WorkoutData.View> history(long ownerId) {
        return workouts.findAllByOwnerIdOrderByPerformedAtDescIdDesc(ownerId).stream().map(Workout::view).toList();
    }

    public List<WorkoutData.View> recent(long ownerId) {
        return workouts.findTop3ByOwnerIdOrderByPerformedAtDescIdDesc(ownerId).stream().map(Workout::view).toList();
    }

    public WorkoutData.View detail(long ownerId, long id) {
        return find(ownerId, id).view();
    }

    @Transactional
    public WorkoutData.View add(long ownerId, WorkoutData.Input input) {
        var ids = input.entries().stream().map(WorkoutData.EntryInput::exerciseId).collect(Collectors.toSet());
        var exercises = catalog.exercisesById(ids);
        var entries = input.entries().stream()
                .map(item -> new WorkoutEntry(exercises.get(item.exerciseId()).name(), item))
                .toList();
        return workouts.save(new Workout(ownerId, input.performedAt(), entries)).view();
    }

    @Transactional
    public void delete(long ownerId, long id) {
        workouts.delete(find(ownerId, id));
    }

    private Workout find(long ownerId, long id) {
        return workouts.findByIdAndOwnerId(id, ownerId)
                .orElseThrow(() -> ApiProblem.notFound("Тренировка не найдена."));
    }
}
