package com.fittrack.service;

import com.fittrack.config.SecurityConfiguration;
import com.fittrack.dto.Nutrition;
import com.fittrack.dto.ProfileData;
import com.fittrack.entity.Account;
import com.fittrack.entity.LoginSession;
import com.fittrack.exception.ApiProblem;
import com.fittrack.repository.AccountRepository;
import com.fittrack.repository.SessionRepository;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AccountService {
    private static final Duration SESSION_DURATION = Duration.ofDays(30);
    private static final int MINIMUM_TARGET_AGE = 18;

    private final AccountRepository accounts;
    private final SessionRepository sessions;
    private final PasswordEncoder passwords;
    private final JwtEncoder tokens;
    private final TargetCalculator targets;
    private final EstimatedEnergyCalculator energyEstimates;

    AccountService(AccountRepository accounts, SessionRepository sessions, PasswordEncoder passwords,
            JwtEncoder tokens, TargetCalculator targets, EstimatedEnergyCalculator energyEstimates) {
        this.accounts = accounts;
        this.sessions = sessions;
        this.passwords = passwords;
        this.tokens = tokens;
        this.targets = targets;
        this.energyEstimates = energyEstimates;
    }

    @Transactional
    public void register(String email, String password, String name) {
        String normalized = normalizeEmail(email);
        if (accounts.findByEmail(normalized).isPresent()) {
            throw ApiProblem.conflict("Этот email уже зарегистрирован.");
        }
        accounts.save(new Account(normalized, hash(password), name.strip(), Account.Role.USER));
    }

    @Transactional
    public String login(String email, String password) {
        Account account = accounts.findByEmail(normalizeEmail(email)).orElseThrow(this::invalidCredentials);
        if (password.getBytes(StandardCharsets.UTF_8).length > 72 || !passwords.matches(password, account.getPasswordHash())) {
            throw invalidCredentials();
        }
        Instant now = Instant.now();
        Instant expires = now.plus(SESSION_DURATION);
        UUID sessionId = UUID.randomUUID();
        sessions.save(new LoginSession(sessionId, account.getId(), expires));
        JwtClaimsSet claims = JwtClaimsSet.builder()
                .issuer(SecurityConfiguration.ISSUER)
                .subject(account.getId().toString())
                .id(sessionId.toString())
                .issuedAt(now)
                .expiresAt(expires)
                .claim("roles", List.of(account.getRole().name()))
                .build();
        return tokens.encode(JwtEncoderParameters.from(JwsHeader.with(MacAlgorithm.HS256).build(), claims))
                .getTokenValue();
    }

    @Transactional
    public void logout(Jwt token) {
        sessions.deleteById(UUID.fromString(token.getId()));
    }

    @Transactional(readOnly = true)
    public ProfileData.View profile(long accountId) {
        return view(findAccount(accountId));
    }

    @Transactional
    public ProfileData.View update(long accountId, ProfileData.Update input) {
        if (input.age() >= MINIMUM_TARGET_AGE) {
            if (input.heightCm() == null || input.weightKg() == null || input.sex() == null
                    || input.activity() == null || input.goal() == null) {
                throw ApiProblem.badRequest("Для расчёта суточной нормы укажите рост, вес, пол, активность и цель.");
            }
            if (input.heightCm() < 100 || input.weightKg() < 30) {
                throw ApiProblem.badRequest("Укажите рост от 100 см и вес от 30 кг.");
            }
        }
        Account account = findAccount(accountId);
        account.update(input);
        return view(account);
    }

    @Transactional
    public void ensureAdmin(String email, String password) {
        String normalized = normalizeEmail(email);
        var existing = accounts.findByEmail(normalized);
        if (existing.isEmpty()) {
            accounts.save(new Account(normalized, hash(password), "Администратор", Account.Role.ADMIN));
        } else if (existing.get().getRole() != Account.Role.ADMIN) {
            throw new IllegalStateException("FITTRACK_ADMIN_EMAIL уже принадлежит обычному пользователю");
        }
    }

    public static long accountId(Jwt token) {
        return Long.parseLong(token.getSubject());
    }

    private ProfileData.View view(Account account) {
        Integer age = account.getAge();
        Nutrition target = age != null && age >= MINIMUM_TARGET_AGE
                ? targets.calculate(account.getWeightKg(), account.getHeightCm(), age,
                        account.getSex(), account.getActivity(), account.getGoal())
                : null;
        Integer estimatedEnergyCalories = age != null && age < MINIMUM_TARGET_AGE
                ? energyEstimates.calculate(age, account.getHeightCm(), account.getWeightKg(),
                        account.getSex(), account.getEnergyActivity())
                : null;
        return new ProfileData.View(account.getEmail(), account.getName(), account.getRole().name(),
                age, account.getHeightCm(), account.getWeightKg(), account.getSex(),
                account.getActivity(), account.getGoal(), target, account.getEnergyActivity(), estimatedEnergyCalories);
    }

    private Account findAccount(long accountId) {
        return accounts.findById(accountId).orElseThrow(() -> ApiProblem.notFound("Аккаунт не найден."));
    }

    private String hash(String password) {
        if (password.length() < 8 || password.getBytes(StandardCharsets.UTF_8).length > 72) {
            throw ApiProblem.badRequest("Пароль должен содержать не менее 8 символов и не более 72 байт.");
        }
        return passwords.encode(password);
    }

    private String normalizeEmail(String email) {
        return email.strip().toLowerCase(Locale.ROOT);
    }

    private RuntimeException invalidCredentials() {
        return ApiProblem.unauthorized("Неверный email или пароль.");
    }
}
