// RateLimiterTests.swift — Unit tests for RateLimiter

import Testing
import Foundation
@testable import Agrisense

struct RateLimiterTests {

    // MARK: - Helpers

    private func freshKey() -> String { "test_\(UUID().uuidString)" }

    // MARK: - Basic Allow / Deny

    @Test func firstRequest_isAllowed() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        #expect(limiter.checkLimit(key: key, maxRequests: 3, timeWindow: 60) == true)
        limiter.reset(key: key)
    }

    @Test func requestsUpToMax_areAllowed() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        for _ in 1...3 {
            #expect(limiter.checkLimit(key: key, maxRequests: 3, timeWindow: 60) == true)
        }
        limiter.reset(key: key)
    }

    @Test func requestExceedingMax_isDenied() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        _ = limiter.checkLimit(key: key, maxRequests: 2, timeWindow: 60)
        _ = limiter.checkLimit(key: key, maxRequests: 2, timeWindow: 60)
        #expect(limiter.checkLimit(key: key, maxRequests: 2, timeWindow: 60) == false)
        limiter.reset(key: key)
    }

    // MARK: - Reset

    @Test func afterReset_requestsAllowedAgain() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        _ = limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 60)
        #expect(limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 60) == false)
        limiter.reset(key: key)
        #expect(limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 60) == true)
        limiter.reset(key: key)
    }

    @Test func clearAll_resetsEverything() {
        let limiter = RateLimiter.shared
        let key1 = freshKey()
        let key2 = freshKey()
        _ = limiter.checkLimit(key: key1, maxRequests: 1, timeWindow: 60)
        _ = limiter.checkLimit(key: key2, maxRequests: 1, timeWindow: 60)
        limiter.clearAll()
        #expect(limiter.checkLimit(key: key1, maxRequests: 1, timeWindow: 60) == true)
        #expect(limiter.checkLimit(key: key2, maxRequests: 1, timeWindow: 60) == true)
        limiter.clearAll()
    }

    // MARK: - Remaining Attempts

    @Test func remainingAttempts_fullyFresh() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        let remaining = limiter.remainingAttempts(key: key, maxRequests: 5, timeWindow: 60)
        #expect(remaining == 5)
    }

    @Test func remainingAttempts_decreasesAfterRequest() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        _ = limiter.checkLimit(key: key, maxRequests: 5, timeWindow: 60)
        let remaining = limiter.remainingAttempts(key: key, maxRequests: 5, timeWindow: 60)
        #expect(remaining == 4)
        limiter.reset(key: key)
    }

    @Test func remainingAttempts_neverNegative() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        _ = limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 60)
        _ = limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 60) // denied
        let remaining = limiter.remainingAttempts(key: key, maxRequests: 1, timeWindow: 60)
        #expect(remaining == 0)
        limiter.reset(key: key)
    }

    // MARK: - Time Until Reset

    @Test func timeUntilReset_nilForUnseenKey() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        #expect(limiter.timeUntilReset(key: key, timeWindow: 60) == nil)
    }

    @Test func timeUntilReset_returnsPositiveAfterRequest() {
        let limiter = RateLimiter.shared
        let key = freshKey()
        _ = limiter.checkLimit(key: key, maxRequests: 5, timeWindow: 60)
        if let timeLeft = limiter.timeUntilReset(key: key, timeWindow: 60) {
            #expect(timeLeft > 0)
            #expect(timeLeft <= 60)
        } else {
            Issue.record("Expected time until reset to be non-nil after a request")
        }
        limiter.reset(key: key)
    }

    // MARK: - Expired Window

    @Test func expiredWindow_allowsNewRequests() async throws {
        let limiter = RateLimiter.shared
        let key = freshKey()
        // Use a very short window (0.1 s) so it expires almost immediately
        _ = limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 0.1)
        #expect(limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 0.1) == false)

        // Wait for window to expire
        try await Task.sleep(nanoseconds: 150_000_000) // 150 ms

        #expect(limiter.checkLimit(key: key, maxRequests: 1, timeWindow: 0.1) == true)
        limiter.reset(key: key)
    }

    // MARK: - Rate Limit Config Sanity

    @Test func rateLimitConfig_loginValues() {
        #expect(RateLimitConfig.loginMaxAttempts == 5)
        #expect(RateLimitConfig.loginTimeWindow == 900)
    }

    @Test func rateLimitConfig_signupValues() {
        #expect(RateLimitConfig.signupMaxAttempts == 3)
        #expect(RateLimitConfig.signupTimeWindow == 3600)
    }
}

// MARK: - RateLimitError Tests

struct RateLimitErrorTests {

    @Test func errorDescription_underOneMinute() {
        let error = RateLimitError.exceeded(retryAfter: 45)
        #expect(error.errorDescription?.contains("45") == true)
    }

    @Test func errorDescription_overOneMinute() {
        let error = RateLimitError.exceeded(retryAfter: 300)
        #expect(error.errorDescription?.contains("minute") == true)
    }

    @Test func errorDescription_exactlyOneMinute() {
        let error = RateLimitError.exceeded(retryAfter: 60)
        #expect(error.errorDescription?.contains("1 minute") == true)
    }
}
