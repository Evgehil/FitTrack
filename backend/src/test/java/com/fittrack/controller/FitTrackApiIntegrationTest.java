package com.fittrack.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.greaterThanOrEqualTo;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

@Tag("integration")
@SpringBootTest(properties = {
    "spring.datasource.url=${FITTRACK_TEST_DB_URL}",
    "spring.datasource.username=${FITTRACK_TEST_DB_USER}",
    "spring.datasource.password=${FITTRACK_TEST_DB_PASSWORD}",
    "fittrack.jwt-secret=fittrack-isolated-test-jwt-signing-key",
    "fittrack.admin-email=admin@fittrack.test",
    "fittrack.admin-password=fittrack-admin-test-password"
})
@AutoConfigureMockMvc
class FitTrackApiIntegrationTest {
    private static final String PASSWORD = "fittrack-user-test-password";
    private static final String DAY = "2026-03-16";

    @Autowired
    private MockMvc api;

    @Autowired
    private ObjectMapper json;

    @Autowired
    private JdbcTemplate database;

    @Autowired
    private PasswordEncoder passwords;

    @Test
    void registersNormalizesEmailAndRevokesOnlyTheSignedOutSession() throws Exception {
        String email = newEmail();
        api.perform(get("/api/profile")).andExpect(status().isUnauthorized());
        api.perform(body(post("/api/auth/register"),
                        Map.of("email", "invalid-email", "password", "short", "name", "")))
                .andExpect(status().isBadRequest());

        register(email.toUpperCase(Locale.ROOT));
        api.perform(body(post("/api/auth/register"),
                        Map.of("email", email, "password", PASSWORD, "name", "Duplicate")))
                .andExpect(status().isConflict());
        api.perform(body(post("/api/auth/login"), Map.of("email", email, "password", "incorrect-password")))
                .andExpect(status().isUnauthorized());

        String hash = database.queryForObject("SELECT password_hash FROM accounts WHERE email = ?", String.class, email);
        assertThat(hash).isNotEqualTo(PASSWORD);
        assertThat(passwords.matches(PASSWORD, hash)).isTrue();

        String first = login(email, PASSWORD);
        String second = login(email, PASSWORD);
        api.perform(authorized(get("/api/profile"), first))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.email").value(email))
                .andExpect(jsonPath("$.role").value("USER"));
        api.perform(authorized(post("/api/auth/logout"), first)).andExpect(status().isNoContent());
        api.perform(authorized(get("/api/profile"), first)).andExpect(status().isUnauthorized());
        api.perform(authorized(get("/api/profile"), second)).andExpect(status().isOk());
    }

    @Test
    void persistsAdultProfileAndRecalculatesOnWeightChange() throws Exception {
        String email = newEmail();
        register(email);
        String user = login(email, PASSWORD);
        api.perform(authorized(body(put("/api/profile"), Map.of("name", "Adult", "age", 18)), user))
                .andExpect(status().isBadRequest());

        api.perform(authorized(body(put("/api/profile"), adultProfile(80)), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.target.calories").value(2759.0))
                .andExpect(jsonPath("$.target.protein").value(206.9))
                .andExpect(jsonPath("$.target.fat").value(76.6))
                .andExpect(jsonPath("$.target.carbs").value(310.4));
        api.perform(authorized(body(put("/api/profile"), adultProfile(82)), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.target.calories").value(2790.0));

        String newSession = login(email, PASSWORD);
        api.perform(authorized(get("/api/profile"), newSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Adult"))
                .andExpect(jsonPath("$.weightKg").value(82.0));
        api.perform(authorized(get("/api/dashboard").param("date", DAY), newSession))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.target.calories").value(2790.0));
    }

    @Test
    void supportsBothDiariesForAMinorAndShowsTheEnergyEstimateWhenAvailable() throws Exception {
        String user = newUser();
        api.perform(authorized(body(put("/api/profile"), Map.of("name", "Teen", "age", 17)), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.target").doesNotExist())
                .andExpect(jsonPath("$.estimatedEnergyCalories").doesNotExist());
        long productId = createdId("/api/foods", food("Teen meal product"), user);
        createdId("/api/meals", meal(productId, 100, "BREAKFAST"), user);
        MvcResult exercises = api.perform(authorized(get("/api/exercises"), user))
                .andExpect(status().isOk()).andReturn();
        long exerciseId = response(exercises).get(0).get("id").asLong();
        createdId("/api/workouts", Map.of(
                "performedAt", DAY + "T18:00:00",
                "entries", List.of(Map.of("exerciseId", exerciseId, "sets", 2, "reps", 10, "weightKg", 0))), user);

        Map<String, Object> profile = Map.of("name", "Teen", "age", 17, "sex", "MALE",
                "heightCm", 175, "weightKg", 65, "energyActivity", "ACTIVE");
        api.perform(authorized(body(put("/api/profile"), profile), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.target").doesNotExist())
                .andExpect(jsonPath("$.estimatedEnergyCalories").value(3240));
        api.perform(authorized(get("/api/dashboard").param("date", DAY), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.estimatedEnergyCalories").value(3240));
    }

    @Test
    void searchesPersonalProductsAndTotalsPortionsOnTheSelectedDay() throws Exception {
        String user = newUser();
        String otherUser = newUser();
        api.perform(authorized(get("/api/foods"), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(greaterThanOrEqualTo(30))));
        long foodId = createdId("/api/foods", food("Тестовая каша"), user);
        MvcResult search = api.perform(authorized(get("/api/foods").param("search", "КАША"), user))
                .andExpect(status().isOk()).andReturn();
        JsonNode personalProduct = response(search).findParents("name").stream()
                .filter(product -> product.path("name").asText().equals("Тестовая каша"))
                .findFirst().orElseThrow();
        assertThat(personalProduct.path("personal").asBoolean()).isTrue();
        api.perform(authorized(get("/api/foods").param("search", "Тестовая каша"), otherUser))
                .andExpect(status().isOk()).andExpect(jsonPath("$", hasSize(0)));

        api.perform(authorized(body(post("/api/meals"), meal(foodId, 0, "BREAKFAST")), user))
                .andExpect(status().isBadRequest());
        api.perform(authorized(body(post("/api/meals"), meal(foodId, 150, "BREAKFAST")), otherUser))
                .andExpect(status().isNotFound());
        createdId("/api/meals", meal(foodId, 150, "BREAKFAST"), user);
        createdId("/api/meals", meal(foodId, 50, "SNACK"), user);
        api.perform(authorized(get("/api/meals").param("date", DAY), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.meals", hasSize(2)))
                .andExpect(jsonPath("$.meals[1].type").value("BREAKFAST"))
                .andExpect(jsonPath("$.meals[1].items[0].grams").value(150.0))
                .andExpect(jsonPath("$.meals[1].total.calories").value(180.0))
                .andExpect(jsonPath("$.total.calories").value(240.0))
                .andExpect(jsonPath("$.total.protein").value(20.0))
                .andExpect(jsonPath("$.total.fat").value(8.0))
                .andExpect(jsonPath("$.total.carbs").value(22.0));
        api.perform(authorized(get("/api/meals").param("date", "2026-03-17"), user))
                .andExpect(status().isOk()).andExpect(jsonPath("$.meals", hasSize(0)));
        api.perform(authorized(get("/api/meals").param("date", DAY), otherUser))
                .andExpect(status().isOk()).andExpect(jsonPath("$.meals", hasSize(0)));
        api.perform(authorized(get("/api/dashboard").param("date", DAY), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.consumed.calories").value(240.0))
                .andExpect(jsonPath("$.recentMeals", hasSize(2)));
    }

    @Test
    void filtersExercisesAndSavesOpensAndDeletesAnOwnedWorkout() throws Exception {
        String user = newUser();
        String otherUser = newUser();
        api.perform(authorized(get("/api/exercises"), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(greaterThanOrEqualTo(20))));
        MvcResult legs = api.perform(authorized(get("/api/exercises").param("muscleGroup", "LEGS"), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(greaterThanOrEqualTo(1))))
                .andExpect(jsonPath("$[*].muscleGroup", everyItem(is("LEGS"))))
                .andReturn();
        long exerciseId = response(legs).get(0).get("id").asLong();
        String performedAt = "2026-03-16T18:30:14";
        long workoutId = createdId("/api/workouts", Map.of(
                "performedAt", performedAt,
                "entries", List.of(Map.of("exerciseId", exerciseId, "sets", 3, "reps", 12, "weightKg", 22.5))), user);
        String path = "/api/workouts/" + workoutId;
        api.perform(authorized(get("/api/workouts"), user))
                .andExpect(status().isOk()).andExpect(jsonPath("$[0].id").value(workoutId));
        api.perform(authorized(get(path), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.performedAt").value(performedAt))
                .andExpect(jsonPath("$.entries[0].sets").value(3))
                .andExpect(jsonPath("$.entries[0].reps").value(12))
                .andExpect(jsonPath("$.entries[0].weightKg").value(22.5));
        api.perform(authorized(get(path), otherUser)).andExpect(status().isNotFound());
        api.perform(authorized(delete(path), otherUser)).andExpect(status().isNotFound());
        api.perform(authorized(get("/api/dashboard").param("date", DAY), user))
                .andExpect(status().isOk()).andExpect(jsonPath("$.recentWorkouts[0].id").value(workoutId));
        api.perform(authorized(delete(path), user)).andExpect(status().isNoContent());
        api.perform(authorized(get("/api/workouts"), user))
                .andExpect(status().isOk()).andExpect(jsonPath("$", hasSize(0)));
    }

    @Test
    void allowsOnlyAdminsToManageCommonCatalogsAndPreservesSavedMealValues() throws Exception {
        String user = newUser();
        String admin = login("admin@fittrack.test", "fittrack-admin-test-password");
        api.perform(authorized(get("/api/profile"), admin))
                .andExpect(status().isOk()).andExpect(jsonPath("$.role").value("ADMIN"));
        api.perform(authorized(get("/api/admin/foods"), user)).andExpect(status().isForbidden());
        api.perform(authorized(get("/api/admin/exercises"), user)).andExpect(status().isForbidden());
        api.perform(authorized(body(post("/api/admin/foods"), food("Forbidden")), user))
                .andExpect(status().isForbidden());

        long foodId = createdId("/api/admin/foods", food("Shared test product"), admin);
        createdId("/api/meals", meal(foodId, 100, "LUNCH"), user);
        String foodPath = "/api/admin/foods/" + foodId;
        api.perform(authorized(body(put(foodPath),
                        Map.of("name", "Updated product", "calories", 200, "protein", 10, "fat", 4, "carbs", 11)),
                        admin))
                .andExpect(status().isOk()).andExpect(jsonPath("$.per100g.calories").value(200.0));
        api.perform(authorized(delete(foodPath), admin)).andExpect(status().isNoContent());
        api.perform(authorized(get("/api/meals").param("date", DAY), user))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.meals[0].items[0].productName").value("Shared test product"))
                .andExpect(jsonPath("$.total.calories").value(120.0));

        long exerciseId = createdId("/api/admin/exercises",
                Map.of("name", "Test exercise", "muscleGroup", "ABS"), admin);
        String exercisePath = "/api/admin/exercises/" + exerciseId;
        api.perform(authorized(body(put(exercisePath),
                        Map.of("name", "Renamed exercise", "muscleGroup", "BACK")), admin))
                .andExpect(status().isOk()).andExpect(jsonPath("$.muscleGroup").value("BACK"));
        api.perform(authorized(delete(exercisePath), admin)).andExpect(status().isNoContent());
        api.perform(authorized(get("/api/admin/exercises"), admin))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.name == 'Renamed exercise')]", hasSize(0)));
    }

    private String newUser() throws Exception {
        String email = newEmail();
        register(email);
        return login(email, PASSWORD);
    }

    private String newEmail() {
        return UUID.randomUUID() + "@fittrack.test";
    }

    private void register(String email) throws Exception {
        api.perform(body(post("/api/auth/register"), Map.of("email", email, "password", PASSWORD, "name", "Test")))
                .andExpect(status().isCreated());
    }

    private String login(String email, String password) throws Exception {
        MvcResult login = api.perform(body(post("/api/auth/login"), Map.of("email", email, "password", password)))
                .andExpect(status().isOk()).andReturn();
        return response(login).get("token").asText();
    }

    private long createdId(String path, Object payload, String token) throws Exception {
        MvcResult result = api.perform(authorized(body(post(path), payload), token))
                .andExpect(status().isCreated()).andReturn();
        return response(result).get("id").asLong();
    }

    private MockHttpServletRequestBuilder body(MockHttpServletRequestBuilder request, Object payload)
            throws Exception {
        return request.contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsBytes(payload));
    }

    private MockHttpServletRequestBuilder authorized(MockHttpServletRequestBuilder request, String token) {
        return request.header(HttpHeaders.AUTHORIZATION, "Bearer " + token);
    }

    private JsonNode response(MvcResult result) throws Exception {
        return json.readTree(result.getResponse().getContentAsByteArray());
    }

    private Map<String, Object> adultProfile(int weightKg) {
        return Map.of("name", "Adult", "age", 30, "heightCm", 180, "weightKg", weightKg,
                "sex", "MALE", "activity", "MODERATE", "goal", "MAINTAIN");
    }

    private Map<String, Object> food(String name) {
        return Map.of("name", name, "calories", 120, "protein", 10, "fat", 4, "carbs", 11);
    }

    private Map<String, Object> meal(long productId, int grams, String type) {
        return Map.of("date", DAY, "type", type, "items", List.of(Map.of("productId", productId, "grams", grams)));
    }
}
