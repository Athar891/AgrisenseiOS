// CropModelTests.swift — Unit tests for Crop model and its computed properties

import Testing
import Foundation
@testable import Agrisense

// MARK: - Crop Initialisation

struct CropInitTests {

    @Test func crop_defaultValues() {
        let now = Date()
        let harvest = Calendar.current.date(byAdding: .day, value: 60, to: now)!
        let crop = Crop(
            name: "Wheat",
            plantingDate: now,
            expectedHarvestDate: harvest,
            fieldLocation: "Field A"
        )
        #expect(crop.name == "Wheat")
        #expect(crop.fieldLocation == "Field A")
        #expect(crop.currentGrowthStage == .seeding)
        #expect(crop.healthStatus == .good)
        #expect(crop.notes == nil)
        #expect(crop.cropImage == nil)
        #expect(!crop.id.isEmpty)
    }

    @Test func crop_customID() {
        let customID = "custom-id-123"
        let now = Date()
        let crop = Crop(
            id: customID,
            name: "Rice",
            plantingDate: now,
            expectedHarvestDate: now.addingTimeInterval(86400 * 90),
            fieldLocation: "Field B"
        )
        #expect(crop.id == customID)
    }

    @Test func crop_codableRoundTrip() throws {
        let now = Date()
        let harvest = now.addingTimeInterval(86400 * 60)
        let original = Crop(
            name: "Maize",
            plantingDate: now,
            expectedHarvestDate: harvest,
            currentGrowthStage: .vegetative,
            healthStatus: .excellent,
            fieldLocation: "Field C",
            notes: "Some notes"
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(original)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(Crop.self, from: data)
        #expect(decoded.id == original.id)
        #expect(decoded.name == original.name)
        #expect(decoded.currentGrowthStage == original.currentGrowthStage)
        #expect(decoded.healthStatus == original.healthStatus)
        #expect(decoded.notes == original.notes)
    }
}

// MARK: - Computed Properties

struct CropComputedPropertyTests {

    @Test func daysUntilHarvest_positive() {
        let now = Date()
        let harvest = Calendar.current.date(byAdding: .day, value: 30, to: now)!
        let crop = Crop(name: "Wheat", plantingDate: now, expectedHarvestDate: harvest, fieldLocation: "F")
        #expect(crop.daysUntilHarvest >= 29 && crop.daysUntilHarvest <= 31)
    }

    @Test func daysUntilHarvest_zero_today() {
        let now = Date()
        let crop = Crop(name: "Wheat", plantingDate: now.addingTimeInterval(-86400 * 5), expectedHarvestDate: now, fieldLocation: "F")
        #expect(crop.daysUntilHarvest >= -1 && crop.daysUntilHarvest <= 1)
    }

    @Test func daysUntilHarvest_negative_overdue() {
        let now = Date()
        let pastHarvest = now.addingTimeInterval(-86400 * 10)
        let crop = Crop(name: "Wheat", plantingDate: now.addingTimeInterval(-86400 * 60), expectedHarvestDate: pastHarvest, fieldLocation: "F")
        #expect(crop.daysUntilHarvest < 0)
    }

    @Test func daysSincePlanting_recentCrop() {
        let planted = Calendar.current.date(byAdding: .day, value: -5, to: Date())!
        let harvest = Calendar.current.date(byAdding: .day, value: 55, to: Date())!
        let crop = Crop(name: "Rice", plantingDate: planted, expectedHarvestDate: harvest, fieldLocation: "F")
        #expect(crop.daysSincePlanting >= 4 && crop.daysSincePlanting <= 6)
    }

    @Test func isOverdue_false_forFutureCrop() {
        let now = Date()
        let crop = Crop(name: "Corn", plantingDate: now.addingTimeInterval(-86400 * 30), expectedHarvestDate: now.addingTimeInterval(86400 * 30), fieldLocation: "F")
        #expect(crop.isOverdue == false)
    }

    @Test func isOverdue_true_forPastCrop() {
        let past = Date().addingTimeInterval(-86400 * 10)
        let crop = Crop(name: "Corn", plantingDate: past.addingTimeInterval(-86400 * 60), expectedHarvestDate: past, fieldLocation: "F")
        #expect(crop.isOverdue == true)
    }

    @Test func progressPercentage_rangeIsZeroToOne() {
        let planted = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let harvest = Calendar.current.date(byAdding: .day, value: 30, to: Date())!
        let crop = Crop(name: "Soybean", plantingDate: planted, expectedHarvestDate: harvest, fieldLocation: "F")
        #expect(crop.progressPercentage >= 0.0)
        #expect(crop.progressPercentage <= 1.0)
    }

    @Test func progressPercentage_atStart_isNearZero() {
        let now = Date()
        let harvest = Calendar.current.date(byAdding: .day, value: 90, to: now)!
        let crop = Crop(name: "Barley", plantingDate: now, expectedHarvestDate: harvest, fieldLocation: "F")
        #expect(crop.progressPercentage < 0.1)
    }

    @Test func progressPercentage_atEnd_isNearOne() {
        let planted = Calendar.current.date(byAdding: .day, value: -90, to: Date())!
        let harvest = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        let crop = Crop(name: "Barley", plantingDate: planted, expectedHarvestDate: harvest, fieldLocation: "F")
        #expect(crop.progressPercentage > 0.9)
    }

    @Test func progressPercentage_clampedTo1_whenOverdue() {
        let planted = Date().addingTimeInterval(-86400 * 100)
        let harvest = Date().addingTimeInterval(-86400 * 10)
        let crop = Crop(name: "Barley", plantingDate: planted, expectedHarvestDate: harvest, fieldLocation: "F")
        #expect(crop.progressPercentage == 1.0)
    }
}

// MARK: - GrowthStage

struct GrowthStageTests {

    @Test func allCasesPresent() {
        #expect(GrowthStage.allCases.count == 7)
    }

    @Test func displayNamesAreNonEmpty() {
        for stage in GrowthStage.allCases {
            #expect(!stage.displayName.isEmpty)
        }
    }

    @Test func iconsAreNonEmpty() {
        for stage in GrowthStage.allCases {
            #expect(!stage.icon.isEmpty)
        }
    }

    @Test func rawValueRoundTrip() throws {
        for stage in GrowthStage.allCases {
            let decoded = try #require(GrowthStage(rawValue: stage.rawValue))
            #expect(decoded == stage)
        }
    }
}

// MARK: - CropHealthStatus

struct CropHealthStatusTests {

    @Test func allCasesPresent() {
        #expect(CropHealthStatus.allCases.count == 5)
    }

    @Test func healthPercentages_inRange() {
        for status in CropHealthStatus.allCases {
            #expect(status.healthPercentage >= 0.0)
            #expect(status.healthPercentage <= 1.0)
        }
    }

    @Test func excellentHasHighestPercentage() {
        #expect(CropHealthStatus.excellent.healthPercentage > CropHealthStatus.good.healthPercentage)
        #expect(CropHealthStatus.good.healthPercentage > CropHealthStatus.fair.healthPercentage)
        #expect(CropHealthStatus.fair.healthPercentage > CropHealthStatus.poor.healthPercentage)
        #expect(CropHealthStatus.poor.healthPercentage > CropHealthStatus.critical.healthPercentage)
    }

    @Test func displayNamesAreNonEmpty() {
        for status in CropHealthStatus.allCases {
            #expect(!status.displayName.isEmpty)
        }
    }
}
