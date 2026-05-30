// CropManagerFilterTests.swift — Unit tests for CropManager's local filter methods

import Testing
import Foundation
@testable import Agrisense

// We test the pure-logic filter methods (getActiveCrops, getCropsNearHarvest,
// getCropsByHealthStatus) without touching Firebase.

@MainActor
struct CropManagerFilterTests {

    // Helper: build a manager with pre-seeded crops
    private func makeManager(crops: [Crop]) -> CropManager {
        let manager = CropManager()
        manager.crops = crops
        return manager
    }

    // Helper crops
    private func futureCrop(name: String, harvestInDays: Int = 60, health: CropHealthStatus = .good) -> Crop {
        let planted = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let harvest = Calendar.current.date(byAdding: .day, value: harvestInDays, to: Date())!
        return Crop(name: name, plantingDate: planted, expectedHarvestDate: harvest, healthStatus: health, fieldLocation: "F")
    }

    private func overdueCrop(name: String = "OldCrop") -> Crop {
        let planted = Date().addingTimeInterval(-86400 * 120)
        let harvest = Date().addingTimeInterval(-86400 * 10)
        return Crop(name: name, plantingDate: planted, expectedHarvestDate: harvest, fieldLocation: "F")
    }

    // MARK: - getActiveCrops

    @Test func getActiveCrops_excludesOverdueCrops() {
        let mgr = makeManager(crops: [
            futureCrop(name: "Wheat"),
            overdueCrop(name: "Rice"),
            futureCrop(name: "Corn")
        ])
        let active = mgr.getActiveCrops()
        #expect(active.count == 2)
        #expect(active.allSatisfy { !$0.isOverdue })
    }

    @Test func getActiveCrops_empty_whenAllOverdue() {
        let mgr = makeManager(crops: [overdueCrop(), overdueCrop(name: "OldRice")])
        #expect(mgr.getActiveCrops().isEmpty)
    }

    @Test func getActiveCrops_all_whenNoneOverdue() {
        let mgr = makeManager(crops: [futureCrop(name: "A"), futureCrop(name: "B")])
        #expect(mgr.getActiveCrops().count == 2)
    }

    // MARK: - getCropsNearHarvest

    @Test func getCropsNearHarvest_default7Days() {
        let mgr = makeManager(crops: [
            futureCrop(name: "Near", harvestInDays: 5),
            futureCrop(name: "Far", harvestInDays: 20)
        ])
        let near = mgr.getCropsNearHarvest()
        #expect(near.count == 1)
        #expect(near.first?.name == "Near")
    }

    @Test func getCropsNearHarvest_customDays() {
        let mgr = makeManager(crops: [
            futureCrop(name: "Near", harvestInDays: 5),
            futureCrop(name: "Medium", harvestInDays: 12),
            futureCrop(name: "Far", harvestInDays: 30)
        ])
        let near = mgr.getCropsNearHarvest(days: 15)
        #expect(near.count == 2)
    }

    @Test func getCropsNearHarvest_excludesOverdue() {
        let mgr = makeManager(crops: [
            overdueCrop(name: "OldCrop"),  // daysUntilHarvest < 0
            futureCrop(name: "Near", harvestInDays: 3)
        ])
        let near = mgr.getCropsNearHarvest()
        #expect(near.allSatisfy { $0.daysUntilHarvest > 0 })
    }

    @Test func getCropsNearHarvest_empty_whenNoneNear() {
        let mgr = makeManager(crops: [futureCrop(name: "Far", harvestInDays: 60)])
        #expect(mgr.getCropsNearHarvest().isEmpty)
    }

    // MARK: - getCropsByHealthStatus

    @Test func getCropsByHealthStatus_returnsMatchingOnly() {
        let mgr = makeManager(crops: [
            futureCrop(name: "Excellent1", health: .excellent),
            futureCrop(name: "Good1", health: .good),
            futureCrop(name: "Excellent2", health: .excellent)
        ])
        let excellent = mgr.getCropsByHealthStatus(.excellent)
        #expect(excellent.count == 2)
        #expect(excellent.allSatisfy { $0.healthStatus == .excellent })
    }

    @Test func getCropsByHealthStatus_empty_whenNoneMatch() {
        let mgr = makeManager(crops: [futureCrop(name: "Good", health: .good)])
        #expect(mgr.getCropsByHealthStatus(.critical).isEmpty)
    }

    @Test func getCropsByHealthStatus_allStatuses_covered() {
        let mgr = makeManager(crops: CropHealthStatus.allCases.map { status in
            futureCrop(name: status.rawValue, health: status)
        })
        for status in CropHealthStatus.allCases {
            let result = mgr.getCropsByHealthStatus(status)
            #expect(result.count == 1)
        }
    }
}
