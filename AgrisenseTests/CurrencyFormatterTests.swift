// CurrencyFormatterTests.swift — Unit tests for CurrencyFormatter

import Testing
@testable import Agrisense

struct CurrencyFormatterTests {

    @Test func format_positivePrice_containsRupeeSymbol() {
        let result = CurrencyFormatter.format(price: 100.0)
        #expect(result.contains("₹"))
    }

    @Test func format_zero_returnsString() {
        let result = CurrencyFormatter.format(price: 0.0)
        #expect(!result.isEmpty)
    }

    @Test func format_largeAmount() {
        let result = CurrencyFormatter.format(price: 100_000.0)
        #expect(!result.isEmpty)
        #expect(result.contains("₹"))
    }

    @Test func format_smallAmount() {
        let result = CurrencyFormatter.format(price: 0.01)
        #expect(!result.isEmpty)
    }

    @Test func format_negativePrice() {
        let result = CurrencyFormatter.format(price: -50.0)
        #expect(!result.isEmpty)
    }

    @Test func format_price_isNonEmpty() {
        let prices: [Double] = [1, 10, 99.99, 1000, 50000]
        for price in prices {
            #expect(!CurrencyFormatter.format(price: price).isEmpty)
        }
    }
}
