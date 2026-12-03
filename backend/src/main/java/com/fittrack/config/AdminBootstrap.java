package com.fittrack.config;

import com.fittrack.service.AccountService;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

@Component
class AdminBootstrap implements ApplicationRunner {
    private final AccountService accounts;
    private final String email;
    private final String password;

    AdminBootstrap(AccountService accounts, @Value("${fittrack.admin-email}") String email,
            @Value("${fittrack.admin-password}") String password) {
        this.accounts = accounts;
        this.email = email;
        this.password = password;
    }

    @Override
    public void run(ApplicationArguments arguments) {
        if (email.isBlank() && password.isBlank()) {
            return;
        }
        if (email.isBlank() || password.isBlank() || !email.contains("@") || email.length() > 254) {
            throw new IllegalArgumentException("Для администратора задайте FITTRACK_ADMIN_EMAIL и FITTRACK_ADMIN_PASSWORD");
        }
        accounts.ensureAdmin(email, password);
    }
}
