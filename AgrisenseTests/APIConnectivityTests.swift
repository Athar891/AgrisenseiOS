// APIConnectivityTests.swift — Live API connectivity tests
//
// These tests hit real external endpoints. They verify:
//   1. The API keys/configs are not placeholder values
//   2. The endpoints respond with expected status codes
//   3. The response can be parsed into our app models
//
// Run: Xcode > Product > Test (requires network access)

import Testing
import Foundation
@testable import Agrisense

// MARK: - Mandi Price API (data.gov.in)

struct MandiAPIConnectivityTests {

    private let baseURL = "https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070"
    private let apiKey = Secrets.mandiAPIKey

    @Test func mandiAPIKey_isNotEmpty() {
        #expect(!Secrets.mandiAPIKey.isEmpty, "Mandi API key must be configured")
    }

    @Test func mandiAPI_returns200() async throws {
        var components = URLComponents(string: baseURL)
        components?.queryItems = [
            URLQueryItem(name: "api-key", value: apiKey),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit", value: "5")
        ]
        guard let url = components?.url else {
            Issue.record("Failed to build Mandi API URL")
            return
        }

        let (_, response) = try await URLSession.shared.data(from: url)
        let http = try #require(response as? HTTPURLResponse)
        #expect(http.statusCode == 200, "Mandi API should return HTTP 200, got \(http.statusCode)")
    }

    @Test func mandiAPI_responseIsParseable() async throws {
        var components = URLComponents(string: baseURL)
        components?.queryItems = [
            URLQueryItem(name: "api-key", value: apiKey),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit", value: "5")
        ]
        guard let url = components?.url else {
            Issue.record("Failed to build Mandi API URL")
            return
        }

        let (data, _) = try await URLSession.shared.data(from: url)
        let apiResponse = try JSONDecoder().decode(MandiAPIResponse.self, from: data)
        #expect(!apiResponse.records.isEmpty, "API should return at least one record")
    }

    @Test func mandiAPI_recordsConvertToMandiCommodityPrice() async throws {
        var components = URLComponents(string: baseURL)
        components?.queryItems = [
            URLQueryItem(name: "api-key", value: apiKey),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit", value: "10")
        ]
        guard let url = components?.url else {
            Issue.record("Failed to build Mandi API URL")
            return
        }

        let (data, _) = try await URLSession.shared.data(from: url)
        let apiResponse = try JSONDecoder().decode(MandiAPIResponse.self, from: data)
        let commodities = apiResponse.records.compactMap { $0.toMandiCommodityPrice() }
        #expect(!commodities.isEmpty, "At least some records should convert successfully")

        // Validate fields on the first converted commodity
        if let first = commodities.first {
            #expect(!first.commodity.isEmpty)
            #expect(!first.state.isEmpty)
            #expect(!first.market.isEmpty)
            #expect(first.modalPrice > 0)
        }
    }
}

// MARK: - Gemini AI API

struct GeminiAPIConnectivityTests {

    private let baseURL = "https://generativelanguage.googleapis.com/v1beta"
    private var apiKey: String { Secrets.geminiAPIKey }

    @Test func geminiAPIKey_isConfigured() {
        let key = Secrets.geminiAPIKey
        #expect(key != "YOUR_GEMINI_API_KEY_HERE", "Gemini API key must be set in .env or environment")
        #expect(!key.isEmpty, "Gemini API key must not be empty")
    }

    @Test func geminiAPI_primaryModel_responds() async throws {
        let key = Secrets.geminiAPIKey
        guard key != "YOUR_GEMINI_API_KEY_HERE" && !key.isEmpty else {
            // Skip if not configured — mark as known issue rather than failure
            withKnownIssue("Gemini API key not configured — skipping live test") {}
            return
        }

        let model = "gemini-2.5-flash"
        let url = URL(string: "\(baseURL)/models/\(model):generateContent?key=\(key)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let requestBody: [String: Any] = [
            "contents": [["parts": [["text": "Say: API test successful"]]]],
            "generationConfig": ["maxOutputTokens": 20]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)
        let http = try #require(response as? HTTPURLResponse)

        // Accept 200 (success) or 429 (rate-limited — API is reachable but quota hit)
        #expect(http.statusCode == 200 || http.statusCode == 429,
                "Gemini API returned unexpected status: \(http.statusCode)")

        if http.statusCode == 200 {
            let geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
            #expect(!geminiResponse.candidates.isEmpty)
            // parts can be nil if the response was safety-filtered
            let text = geminiResponse.candidates.first?.content.parts?.first?.text
            if let text {
                #expect(!text.isEmpty)
            }
        }
    }

    @Test func geminiAPI_modelList_reachable() async throws {
        let key = Secrets.geminiAPIKey
        guard key != "YOUR_GEMINI_API_KEY_HERE" && !key.isEmpty else {
            withKnownIssue("Gemini API key not configured — skipping live test") {}
            return
        }

        let url = URL(string: "\(baseURL)/models?key=\(key)")!
        let (_, response) = try await URLSession.shared.data(from: url)
        let http = try #require(response as? HTTPURLResponse)
        #expect(http.statusCode == 200, "Gemini models endpoint should be reachable")
    }
}

// MARK: - OpenWeather API

struct OpenWeatherAPIConnectivityTests {

    private let baseURL = "https://api.openweathermap.org/data/2.5/weather"

    @Test func openWeatherAPIKey_isConfigured() {
        let key = Secrets.openWeatherAPIKey
        #expect(key != "YOUR_OPENWEATHER_API_KEY_HERE", "OpenWeather API key must be configured")
        #expect(!key.isEmpty)
    }

    @Test func openWeatherAPI_fetchesWeather_forNewDelhi() async throws {
        let key = Secrets.openWeatherAPIKey
        guard key != "YOUR_OPENWEATHER_API_KEY_HERE" && !key.isEmpty else {
            withKnownIssue("OpenWeather API key not configured — skipping live test") {}
            return
        }

        // Use New Delhi coordinates for a reliable test location
        let lat = 28.6139
        let lon = 77.2090
        guard let url = URL(string: "\(baseURL)?lat=\(lat)&lon=\(lon)&appid=\(key)&units=metric") else {
            Issue.record("Bad URL")
            return
        }

        let (data, response) = try await URLSession.shared.data(from: url)
        let http = try #require(response as? HTTPURLResponse)

        #expect(http.statusCode == 200 || http.statusCode == 401,
                "Expected 200 (success) or 401 (invalid key), got \(http.statusCode)")

        if http.statusCode == 200 {
            let weather = try JSONDecoder().decode(WeatherData.self, from: data)
            #expect(weather.name != nil && !(weather.name?.isEmpty ?? true))
            if let main = weather.main {
                #expect(main.temp > -100 && main.temp < 100)
            }
        } else if http.statusCode == 401 {
            Issue.record("OpenWeather API key is invalid or expired")
        }
    }
}

// MARK: - Cloudinary API

struct CloudinaryAPIConnectivityTests {

    @Test func cloudinaryConfig_isConfigured() {
        #expect(Secrets.cloudinaryCloudName != "YOUR_CLOUD_NAME_HERE")
        #expect(!Secrets.cloudinaryCloudName.isEmpty)
        #expect(!Secrets.cloudinaryUploadPreset.isEmpty)
    }

    @Test func cloudinaryUploadEndpoint_isReachable() async throws {
        let cloudName = Secrets.cloudinaryCloudName
        guard cloudName != "YOUR_CLOUD_NAME_HERE" && !cloudName.isEmpty else {
            withKnownIssue("Cloudinary not configured — skipping live test") {}
            return
        }

        let url = URL(string: "https://api.cloudinary.com/v1_1/\(cloudName)/image/upload")!
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"

        let (_, response) = try await URLSession.shared.data(for: request)
        let http = try #require(response as? HTTPURLResponse)

        // HEAD on the upload endpoint returns 405 (Method Not Allowed for HEAD)
        // or 200; either means the endpoint is reachable
        #expect(http.statusCode != 0, "Cloudinary endpoint should be reachable")
        #expect(http.statusCode < 500, "Cloudinary endpoint should not return server error")
    }
}

// MARK: - Network Connectivity Baseline

struct NetworkBaselineTests {

    @Test func internet_isReachable() async throws {
        // Basic connectivity check — if this fails, all network tests are expected to fail
        let url = URL(string: "https://www.google.com")!
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        let (_, response) = try await URLSession.shared.data(for: request)
        let http = try #require(response as? HTTPURLResponse)
        #expect(http.statusCode == 200, "Basic internet connectivity test failed")
    }
}
