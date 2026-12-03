package com.fittrack.repository;

import com.fittrack.entity.Workout;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface WorkoutRepository extends JpaRepository<Workout, Long> {
    List<Workout> findAllByOwnerIdOrderByPerformedAtDescIdDesc(long ownerId);

    List<Workout> findTop3ByOwnerIdOrderByPerformedAtDescIdDesc(long ownerId);

    Optional<Workout> findByIdAndOwnerId(long id, long ownerId);
}
