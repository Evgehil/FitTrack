package com.fittrack.repository;

import com.fittrack.entity.LoginSession;

import java.time.Instant;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SessionRepository extends JpaRepository<LoginSession, UUID> {
    boolean existsByIdAndExpiresAtAfter(UUID id, Instant now);
}
