package com.fittrack.controller;

import com.fittrack.dto.AuthData;
import com.fittrack.dto.ProfileData;
import com.fittrack.service.AccountService;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
class AccountController {
    private final AccountService accounts;

    AccountController(AccountService accounts) {
        this.accounts = accounts;
    }

    @PostMapping("/auth/register")
    @ResponseStatus(HttpStatus.CREATED)
    void register(@Valid @RequestBody AuthData.Registration input) {
        accounts.register(input.email(), input.password(), input.name());
    }

    @PostMapping("/auth/login")
    AuthData.Token login(@Valid @RequestBody AuthData.Credentials input) {
        return new AuthData.Token(accounts.login(input.email(), input.password()));
    }

    @PostMapping("/auth/logout")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void logout(@AuthenticationPrincipal Jwt token) {
        accounts.logout(token);
    }

    @GetMapping("/profile")
    ProfileData.View profile(@AuthenticationPrincipal Jwt token) {
        return accounts.profile(AccountService.accountId(token));
    }

    @PutMapping("/profile")
    ProfileData.View update(@AuthenticationPrincipal Jwt token, @Valid @RequestBody ProfileData.Update input) {
        return accounts.update(AccountService.accountId(token), input);
    }

}
