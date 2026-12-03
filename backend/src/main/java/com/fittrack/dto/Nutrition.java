package com.fittrack.dto;

public record Nutrition(double calories, double protein, double fat, double carbs) {
    public static final Nutrition ZERO = new Nutrition(0, 0, 0, 0);

    public Nutrition multiply(double multiplier) {
        return new Nutrition(calories * multiplier, protein * multiplier, fat * multiplier, carbs * multiplier);
    }

    public Nutrition add(Nutrition other) {
        return new Nutrition(calories + other.calories, protein + other.protein, fat + other.fat, carbs + other.carbs);
    }

    public Nutrition rounded() {
        return new Nutrition(round(calories), round(protein), round(fat), round(carbs));
    }

    private static double round(double amount) {
        return Math.round(amount * 10) / 10.0;
    }
}
