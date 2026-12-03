package com.fittrack.entity;

import com.fittrack.dto.ProfileData;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "accounts")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Account {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String email;
    private String passwordHash;
    private String name;

    @Enumerated(EnumType.STRING)
    private Role role;

    private Integer age;

    @Column(name = "height_cm")
    private Double heightCm;

    @Column(name = "weight_kg")
    private Double weightKg;

    @Enumerated(EnumType.STRING)
    private ProfileData.Sex sex;

    @Enumerated(EnumType.STRING)
    private ProfileData.Activity activity;

    @Enumerated(EnumType.STRING)
    private ProfileData.EnergyActivity energyActivity;

    @Enumerated(EnumType.STRING)
    private ProfileData.Goal goal;

    public Account(String email, String passwordHash, String name, Role role) {
        this.email = email;
        this.passwordHash = passwordHash;
        this.name = name;
        this.role = role;
    }

    public void update(ProfileData.Update data) {
        name = data.name().strip();
        age = data.age();
        heightCm = data.heightCm();
        weightKg = data.weightKg();
        sex = data.sex();
        activity = data.activity();
        energyActivity = data.energyActivity();
        goal = data.goal();
    }

    public enum Role {
        USER, ADMIN
    }
}
