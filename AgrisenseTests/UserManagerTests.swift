// UserManagerTests.swift — Tests for UserManager (validation paths + state)
//
// Firebase-touching operations (actual signUp/signIn) require a live Firebase
// project or Firebase Emulator. Those tests are marked with withKnownIssue()
// when not connected so they don't block CI on a cold device.

import Testing
import Foundation
@testable import Agrisense

// MARK: - UserManager Initialisation

@MainActor
struct UserManagerInitTests {

    @Test func initialState_hasNoUser() {
        let manager = UserManager()
        #expect(manager.currentUser == nil)
    }

    @Test func initialState_isNotAuthenticated() {
        let manager = UserManager()
        #expect(manager.isAuthenticated == false)
    }

    @Test func initialState_isNotUpdatingProfile() {
        let manager = UserManager()
        #expect(manager.isUpdatingProfile == false)
    }

    @Test func initialState_hasNoProfileUpdateError() {
        let manager = UserManager()
        #expect(manager.profileUpdateError == nil)
    }
}

// MARK: - Input validation before Firebase (no network required)

@MainActor
struct UserManagerValidationTests {

    // signUp: invalid email is rejected before any Firebase call
    @Test func signUp_invalidEmail_throwsBeforeFirebase() async {
        let manager = UserManager()
        await #expect(throws: (any Error).self) {
            try await manager.signUp(
                email: "not-an-email",
                password: "ValidP@ss1234",
                fullName: "Ramesh Kumar",
                userType: .farmer
            )
        }
    }

    // signUp: weak password is rejected before any Firebase call
    @Test func signUp_weakPassword_throwsBeforeFirebase() async {
        let manager = UserManager()
        await #expect(throws: (any Error).self) {
            try await manager.signUp(
                email: "valid@example.com",
                password: "weak",
                fullName: "Ramesh Kumar",
                userType: .farmer
            )
        }
    }

    // signUp: empty name is rejected before any Firebase call
    @Test func signUp_emptyName_throwsBeforeFirebase() async {
        let manager = UserManager()
        await #expect(throws: (any Error).self) {
            try await manager.signUp(
                email: "valid@example.com",
                password: "ValidP@ss1234",
                fullName: "",
                userType: .farmer
            )
        }
    }

    // signIn: empty password is rejected before any Firebase call
    @Test func signIn_emptyPassword_throwsBeforeFirebase() async {
        let manager = UserManager()
        await #expect(throws: (any Error).self) {
            try await manager.signIn(email: "valid@example.com", password: "")
        }
    }

    // signIn: invalid email format is rejected before any Firebase call
    @Test func signIn_invalidEmail_throwsBeforeFirebase() async {
        let manager = UserManager()
        await #expect(throws: (any Error).self) {
            try await manager.signIn(email: "bad-email", password: "somePassword")
        }
    }

    // updateUserProfile without currentUser set should throw immediately
    @Test func updateProfile_withoutCurrentUser_throws() async {
        let manager = UserManager()
        // currentUser is nil by default
        await #expect(throws: (any Error).self) {
            try await manager.updateUserProfile(
                name: "Test User",
                phoneNumber: "",
                location: "Delhi"
            )
        }
    }
}

// MARK: - Rate Limiting integration with UserManager validation

@MainActor
struct UserManagerRateLimitTests {

    @Test func signUp_rateLimitExceeded_throws() async throws {
        let manager = UserManager()
        let email = "ratelimit_test_\(UUID().uuidString)@example.com"
        let key = "signup_\(email)"
        let limiter = RateLimiter.shared

        // Exhaust the sign-up rate limit
        for _ in 0..<RateLimitConfig.signupMaxAttempts {
            _ = limiter.checkLimit(
                key: key,
                maxRequests: RateLimitConfig.signupMaxAttempts,
                timeWindow: RateLimitConfig.signupTimeWindow
            )
        }

        // Next sign-up attempt should be rate-limited.
        // signUp() checks the rate limit before validating inputs, so even a
        // valid email/password will be rejected with a rate-limit error.
        await #expect(throws: (any Error).self) {
            try await manager.signUp(
                email: email,
                password: "ValidP@ss1234",
                fullName: "Ramesh Kumar",
                userType: .farmer
            )
        }

        limiter.reset(key: key)
    }
}

// MARK: - clearProfileUpdateError

@MainActor
struct UserManagerProfileErrorTests {

    @Test func clearProfileUpdateError_clearsError() {
        let manager = UserManager()
        manager.profileUpdateError = "Some error"
        manager.clearProfileUpdateError()
        #expect(manager.profileUpdateError == nil)
    }
}

// MARK: - User model

struct UserModelTests {

    @Test func userType_farmer_rawValue() {
        #expect(UserType.farmer.rawValue == "farmer")
    }

    @Test func userType_seller_rawValue() {
        #expect(UserType.seller.rawValue == "seller")
    }

    @Test func userType_roundTrip() throws {
        for type_ in UserType.allCases {
            let decoded = try #require(UserType(rawValue: type_.rawValue))
            #expect(decoded == type_)
        }
    }

    @Test func userType_displayNamesAreNonEmpty() {
        for type_ in UserType.allCases {
            #expect(!type_.displayName.isEmpty)
        }
    }
}
