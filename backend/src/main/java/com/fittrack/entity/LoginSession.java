package com.fittrack.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "login_sessions")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LoginSession {
    @Id
    private UUID id;

    private Long accountId;
    private Instant expiresAt;

    public LoginSession(UUID id, long accountId, Instant expiresAt) {
        this.id = id;
        this.accountId = accountId;
        this.expiresAt = expiresAt;
    }
}
