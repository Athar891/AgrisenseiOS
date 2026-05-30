// IntegrationTests.swift — Integration tests (no live Firebase/network)
//
// These tests wire multiple components together and verify their interactions
// using real in-memory objects (no mocks needed for pure-logic paths).

import Testing
import Foundation
@testable import Agrisense

// MARK: - InputValidator ↔ UserManager validation pipeline

struct InputValidatorIntegrationTests {

    // Mirrors the validation chain UserManager.signUp calls before hitting Firebase.
    private func validateSignUpInputs(email: String, password: String, name: String) throws {
        try InputValidator.validateEmail(email)
        try InputValidator.validatePassword(password)
        try InputValidator.validateName(name, fieldName: "Full Name")
    }

    @Test func validSignUpInputs_passValidation() throws {
        #expect(throws: Never.self) {
            try validateSignUpInputs(
                email: "farmer@agrisense.com",
                password: "GoodPass99!",
                name: "Ramesh Kumar"
            )
        }
    }

    @Test func invalidEmail_blocksSignUp() throws {
        #expect(throws: (any Error).self) {
            try validateSignUpInputs(
                email: "not-an-email",
                password: "GoodPass99!",
                name: "Ramesh Kumar"
            )
        }
    }

    @Test func weakPassword_blocksSignUp() throws {
        #expect(throws: (any Error).self) {
            try validateSignUpInputs(
                email: "farmer@agrisense.com",
                password: "weak",
                name: "Ramesh Kumar"
            )
        }
    }

    @Test func invalidName_blocksSignUp() throws {
        #expect(throws: (any Error).self) {
            try validateSignUpInputs(
                email: "farmer@agrisense.com",
                password: "GoodPass99!",
                name: "1"
            )
        }
    }
}

// MARK: - RateLimiter ↔ UserManager integration

struct RateLimiterIntegrationTests {

    @Test func rateLimiter_blocksAfterLoginMaxAttempts() {
        let limiter = RateLimiter.shared
        let email = "test_integration_\(UUID().uuidString)@example.com"
        let key = "login_\(email)"

        // Exhaust the login attempts
        for i in 0..<RateLimitConfig.loginMaxAttempts {
            let allowed = limiter.checkLimit(
                key: key,
                maxRequests: RateLimitConfig.loginMaxAttempts,
                timeWindow: RateLimitConfig.loginTimeWindow
            )
            #expect(allowed == true, "Attempt \(i + 1) should be allowed")
        }

        // Next attempt should be denied
        let denied = limiter.checkLimit(
            key: key,
            maxRequests: RateLimitConfig.loginMaxAttempts,
            timeWindow: RateLimitConfig.loginTimeWindow
        )
        #expect(denied == false)

        limiter.reset(key: key)
    }

    @Test func rateLimiter_allowsAfterReset() {
        let limiter = RateLimiter.shared
        let key = "login_reset_test_\(UUID().uuidString)"

        // Fill the bucket
        for _ in 0..<RateLimitConfig.loginMaxAttempts {
            _ = limiter.checkLimit(key: key, maxRequests: RateLimitConfig.loginMaxAttempts, timeWindow: RateLimitConfig.loginTimeWindow)
        }
        #expect(limiter.checkLimit(key: key, maxRequests: RateLimitConfig.loginMaxAttempts, timeWindow: RateLimitConfig.loginTimeWindow) == false)

        limiter.reset(key: key)

        // After reset the first request should be allowed again
        #expect(limiter.checkLimit(key: key, maxRequests: RateLimitConfig.loginMaxAttempts, timeWindow: RateLimitConfig.loginTimeWindow) == true)
        limiter.reset(key: key)
    }
}

// MARK: - CropManager ↔ Crop model integration

@MainActor
struct CropManagerCropModelIntegrationTests {

    @Test func addingCrops_updatesLocalState() {
        let manager = CropManager()
        let now = Date()

        let cropA = Crop(
            name: "Wheat",
            plantingDate: now,
            expectedHarvestDate: now.addingTimeInterval(86400 * 60),
            healthStatus: .excellent,
            fieldLocation: "Field A"
        )
        let cropB = Crop(
            name: "Rice",
            plantingDate: now,
            expectedHarvestDate: now.addingTimeInterval(86400 * 3), // near harvest
            healthStatus: .good,
            fieldLocation: "Field B"
        )
        let overdueCrop = Crop(
            name: "OldCorn",
            plantingDate: now.addingTimeInterval(-86400 * 120),
            expectedHarvestDate: now.addingTimeInterval(-86400 * 10),
            healthStatus: .poor,
            fieldLocation: "Field C"
        )

        manager.crops = [cropA, cropB, overdueCrop]

        // Active crops should exclude the overdue one
        let active = manager.getActiveCrops()
        #expect(active.count == 2)
        #expect(!active.contains { $0.name == "OldCorn" })

        // Near harvest: Rice (3 days) should be included; Wheat (60 days) should not
        let nearHarvest = manager.getCropsNearHarvest(days: 7)
        #expect(nearHarvest.count == 1)
        #expect(nearHarvest.first?.name == "Rice")

        // Health filter
        let excellent = manager.getCropsByHealthStatus(.excellent)
        #expect(excellent.count == 1)
        #expect(excellent.first?.name == "Wheat")
    }

    @Test func cropModel_computedProperties_consistentWithManager() {
        let manager = CropManager()
        let now = Date()

        let crop = Crop(
            name: "Soybean",
            plantingDate: now.addingTimeInterval(-86400 * 30),
            expectedHarvestDate: now.addingTimeInterval(86400 * 30),
            healthStatus: .fair,
            fieldLocation: "Field D"
        )
        manager.crops = [crop]

        let active = manager.getActiveCrops()
        #expect(active.count == 1)
        #expect(active.first?.progressPercentage ?? 0 > 0)
        #expect(active.first?.isOverdue == false)
    }
}

// MARK: - MandiPriceService data pipeline

@MainActor
struct MandiPriceServiceDataPipelineTests {

    // Decode a MandiRecord from a JSON string (FlexiblePrice only has a custom init(from decoder:))
    private func makeRecord(json: String) throws -> MandiRecord {
        return try JSONDecoder().decode(MandiRecord.self, from: Data(json.utf8))
    }

    @Test func mandiRecord_convertsToMandiCommodityPrice() throws {
        let record = try makeRecord(json: """
        {
            "state": "Punjab",
            "district": "Ludhiana",
            "market": "Khanna",
            "commodity": "Wheat",
            "variety": "Sharbati",
            "arrival_date": "01/05/2025",
            "min_price": 2200,
            "max_price": 2400,
            "modal_price": 2300
        }
        """)

        let commodity = record.toMandiCommodityPrice()
        #expect(commodity != nil)
        #expect(commodity?.commodity == "Wheat")
        #expect(commodity?.state == "Punjab")
        #expect(commodity?.modalPrice == 2300)
        #expect(commodity?.minPrice == 2200)
        #expect(commodity?.maxPrice == 2400)
    }

    @Test func mandiRecord_nilWhenModalPriceMissing() throws {
        let record = try makeRecord(json: """
        {
            "state": "Punjab",
            "district": "Ludhiana",
            "market": "Khanna",
            "commodity": "Wheat"
        }
        """)
        #expect(record.toMandiCommodityPrice() == nil)
    }

    @Test func mandiRecord_usesModalAsFallbackForMinMax() throws {
        let record = try makeRecord(json: """
        {
            "state": "Haryana",
            "district": "Karnal",
            "market": "Gharaunda",
            "commodity": "Rice",
            "modal_price": 3500
        }
        """)
        let commodity = record.toMandiCommodityPrice()
        #expect(commodity?.minPrice == 3500)
        #expect(commodity?.maxPrice == 3500)
        #expect(commodity?.modalPrice == 3500)
    }

    @Test func mandiRecord_handlesStringPrices() throws {
        let record = try makeRecord(json: """
        {
            "state": "Gujarat",
            "district": "Rajkot",
            "market": "Rajkot",
            "commodity": "Cotton",
            "min_price": "5800",
            "max_price": "6200",
            "modal_price": "6000"
        }
        """)
        let commodity = record.toMandiCommodityPrice()
        #expect(commodity?.modalPrice == 6000)
        #expect(commodity?.minPrice == 5800)
        #expect(commodity?.maxPrice == 6200)
    }

    @Test func mandiRecord_handlesStringPricesWithCommas() throws {
        let record = try makeRecord(json: """
        {
            "state": "Maharashtra",
            "district": "Pune",
            "market": "Pune",
            "commodity": "Onion",
            "modal_price": "1,500",
            "min_price": "1,200",
            "max_price": "1,800"
        }
        """)
        let commodity = record.toMandiCommodityPrice()
        #expect(commodity?.modalPrice == 1500)
        #expect(commodity?.minPrice == 1200)
        #expect(commodity?.maxPrice == 1800)
    }
}
