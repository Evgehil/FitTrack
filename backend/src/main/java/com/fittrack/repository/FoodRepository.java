package com.fittrack.repository;

import com.fittrack.entity.Food;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface FoodRepository extends JpaRepository<Food, Long> {
    @Query("""
            select food from Food food
            where (food.ownerId is null or food.ownerId = :ownerId)
            order by food.name, food.id
            """)
    List<Food> findVisible(@Param("ownerId") long ownerId);

    @Query("""
            select food from Food food
            where food.id in :ids and (food.ownerId is null or food.ownerId = :ownerId)
            """)
    List<Food> findVisible(@Param("ownerId") long ownerId, @Param("ids") Collection<Long> ids);

    List<Food> findAllByOwnerIdIsNullOrderByNameAscIdAsc();

    Optional<Food> findByIdAndOwnerIdIsNull(long id);
}
