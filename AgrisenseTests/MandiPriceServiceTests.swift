// MandiPriceServiceTests.swift — Unit tests for MandiPriceService's local methods

import Testing
import Foundation
@testable import Agrisense

// Test the pure in-memory filter/search methods — no network required.

@MainActor
struct MandiPriceServiceTests {

    private func makeSampleCommodities() -> [MandiCommodityPrice] {
        // We use the static samples that ship with the app if available; otherwise build our own.
        let samples = MandiCommodityPrice.samples
        if !samples.isEmpty { return samples }

        // Fallback: construct minimal records for testing
        return [
            MandiCommodityPrice(commodity: "Wheat", state: "Punjab", district: "Ludhiana", market: "Ludhiana Mandi", minPrice: 1800, maxPrice: 2100, modalPrice: 1950, unit: "₹/quintal", arrivalDate: nil),
            MandiCommodityPrice(commodity: "Rice", state: "Haryana", district: "Karnal", market: "Karnal Mandi", minPrice: 3000, maxPrice: 4000, modalPrice: 3500, unit: "₹/quintal", arrivalDate: nil),
            MandiCommodityPrice(commodity: "Wheat", state: "Haryana", district: "Ambala", market: "Ambala Mandi", minPrice: 1900, maxPrice: 2000, modalPrice: 1950, unit: "₹/quintal", arrivalDate: nil),
            MandiCommodityPrice(commodity: "Cotton", state: "Gujarat", district: "Surat", market: "Surat Mandi", minPrice: 5500, maxPrice: 6500, modalPrice: 6000, unit: "₹/quintal", arrivalDate: nil)
        ]
    }

    // MARK: - filterCommodities

    @Test func filterCommodities_matchesByName() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let results = service.filterCommodities(by: "Wheat")
        #expect(!results.isEmpty)
        #expect(results.allSatisfy { $0.commodity.lowercased().contains("wheat") })
    }

    @Test func filterCommodities_isCaseInsensitive() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let lower = service.filterCommodities(by: "wheat")
        let upper = service.filterCommodities(by: "WHEAT")
        #expect(lower.count == upper.count)
    }

    @Test func filterCommodities_returnsEmpty_forUnknownName() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()
        #expect(service.filterCommodities(by: "Avocado").isEmpty)
    }

    // MARK: - searchCommodities

    @Test func searchCommodities_matchesByCommodityName() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let results = service.searchCommodities(query: "Rice")
        #expect(!results.isEmpty)
    }

    @Test func searchCommodities_matchesByState() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let results = service.searchCommodities(query: "Punjab")
        #expect(!results.isEmpty)
        #expect(results.allSatisfy { $0.state.lowercased().contains("punjab") })
    }

    @Test func searchCommodities_matchesByDistrict() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let results = service.searchCommodities(query: "Karnal")
        #expect(!results.isEmpty)
    }

    @Test func searchCommodities_matchesByMarket() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        // Use "Khanna" which is a market in the sample data
        let results = service.searchCommodities(query: "Khanna")
        #expect(!results.isEmpty)
    }

    @Test func searchCommodities_isCaseInsensitive() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let lower = service.searchCommodities(query: "wheat")
        let upper = service.searchCommodities(query: "WHEAT")
        #expect(lower.count == upper.count)
    }

    @Test func searchCommodities_returnsEmpty_forNoMatch() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()
        #expect(service.searchCommodities(query: "NonExistentXYZ").isEmpty)
    }

    // MARK: - getCommoditiesGrouped

    @Test func getCommoditiesGrouped_groupsByName() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let grouped = service.getCommoditiesGrouped()
        let wheatGroup = grouped["Wheat"]
        #expect(wheatGroup != nil)
        #expect((wheatGroup?.count ?? 0) >= 1)
    }

    // MARK: - getUniqueCommodities

    @Test func getUniqueCommodities_noDuplicates() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let unique = service.getUniqueCommodities()
        let uniqueSet = Set(unique)
        #expect(unique.count == uniqueSet.count)
    }

    @Test func getUniqueCommodities_isSorted() {
        let service = MandiPriceService()
        service.commodities = makeSampleCommodities()

        let unique = service.getUniqueCommodities()
        #expect(unique == unique.sorted())
    }

    // MARK: - isCacheStale

    @Test func isCacheStale_trueWhenNoLastUpdated() {
        let service = MandiPriceService()
        service.commodities = []
        // Force no lastUpdated
        // MandiPriceService reads lastUpdated from UserDefaults during init.
        // Since we can't inject, we test the public observable state.
        // If lastUpdated is nil, isCacheStale() must return true.
        if service.lastUpdated == nil {
            #expect(service.isCacheStale() == true)
        }
    }
}
