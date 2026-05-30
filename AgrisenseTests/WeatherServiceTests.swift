// WeatherServiceTests.swift — Unit tests for WeatherService's local processing logic

import Testing
import Foundation
@testable import Agrisense

struct WeatherServiceTests {

    private func makeService() -> WeatherService { WeatherService() }

    private func makeForecastItem(dayOffset: Int, hour: Int, temp: Double, condition: String = "Clear") -> ForecastItem {
        let calendar = Calendar.current
        let baseDate = calendar.startOfDay(for: Date())
        var components = calendar.dateComponents([.year, .month, .day], from: baseDate)
        components.day! += dayOffset
        components.hour = hour
        components.minute = 0
        components.second = 0
        let date = calendar.date(from: components) ?? Date()
        let dt = date.timeIntervalSince1970

        let main = Main(temp: temp, feelsLike: temp - 2, tempMin: temp - 5, tempMax: temp + 5, humidity: 60, pressure: 1013)
        let weather = [Weather(main: condition, description: condition.lowercased(), icon: "01d")]
        return ForecastItem(dt: dt, main: main, weather: weather, wind: nil, visibility: nil, dtTxt: "")
    }

    // MARK: - processDailyForecast

    @Test func processDailyForecast_returnsUpTo3Days() {
        let service = makeService()

        // Create items for tomorrow, day+2, day+3
        var items: [ForecastItem] = []
        for dayOffset in 1...3 {
            for hour in stride(from: 0, through: 21, by: 3) {
                items.append(makeForecastItem(dayOffset: dayOffset, hour: hour, temp: Double(25 + dayOffset)))
            }
        }

        let forecast = WeatherForecastData(list: items, city: City(name: "Delhi", country: "IN"))
        let daily = service.processDailyForecast(from: forecast)
        #expect(daily.count <= 3)
        #expect(daily.count > 0)
    }

    @Test func processDailyForecast_picksNearNoonItem() {
        let service = makeService()

        // Provide two items for tomorrow: 6 AM (cold) and 12 PM (hot)
        let earlyItem = makeForecastItem(dayOffset: 1, hour: 6, temp: 15.0, condition: "Fog")
        let noonItem = makeForecastItem(dayOffset: 1, hour: 12, temp: 30.0, condition: "Clear")

        let forecast = WeatherForecastData(list: [earlyItem, noonItem], city: City(name: "Mumbai", country: "IN"))
        let daily = service.processDailyForecast(from: forecast)

        // The noon item should be chosen (closer to noon)
        if let first = daily.first {
            #expect(first.weather.main == "Clear")
        }
    }

    @Test func processDailyForecast_excludesToday() {
        let service = makeService()

        // Items for today and tomorrow
        let todayItem = makeForecastItem(dayOffset: 0, hour: 12, temp: 20.0)
        let tomorrowItem = makeForecastItem(dayOffset: 1, hour: 12, temp: 25.0)

        let forecast = WeatherForecastData(list: [todayItem, tomorrowItem], city: City(name: "Chennai", country: "IN"))
        let daily = service.processDailyForecast(from: forecast)

        // processDailyForecast starts from tomorrow — today should not appear
        #expect(daily.count <= 1)
    }

    @Test func processDailyForecast_emptyWhenNoItems() {
        let service = makeService()
        let forecast = WeatherForecastData(list: [], city: City(name: "Bengaluru", country: "IN"))
        let daily = service.processDailyForecast(from: forecast)
        #expect(daily.isEmpty)
    }

    @Test func processDailyForecast_computesCorrectMinMaxTemps() {
        let service = makeService()

        // 3 items for tomorrow at different temps
        let items = [
            makeForecastItem(dayOffset: 1, hour: 6, temp: 10.0),
            makeForecastItem(dayOffset: 1, hour: 12, temp: 30.0),
            makeForecastItem(dayOffset: 1, hour: 18, temp: 20.0)
        ]

        let forecast = WeatherForecastData(list: items, city: City(name: "Kolkata", country: "IN"))
        let daily = service.processDailyForecast(from: forecast)

        if let first = daily.first {
            #expect(first.minTemp == 10.0)
            #expect(first.maxTemp == 30.0)
        }
    }
}

// MARK: - DailyForecast computed properties

struct DailyForecastTests {

    private func makeDailyForecast(date: Date) -> DailyForecast {
        DailyForecast(
            date: date,
            minTemp: 15.0,
            maxTemp: 28.0,
            weather: Weather(main: "Clouds", description: "overcast clouds", icon: "04d"),
            humidity: 70
        )
    }

    @Test func dayName_isNonEmpty() {
        let df = makeDailyForecast(date: Date())
        #expect(!df.dayName.isEmpty)
    }

    @Test func shortDayName_isNonEmpty() {
        let df = makeDailyForecast(date: Date())
        #expect(!df.shortDayName.isEmpty)
    }

    @Test func shortDayName_isShorterThanDayName() {
        let df = makeDailyForecast(date: Date())
        #expect(df.shortDayName.count <= df.dayName.count)
    }
}
