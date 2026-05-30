//
//  AgrisenseTests.swift
//  AgrisenseTests
//
//  Created by Athar Reza on 09/08/25.
//

import Testing
import Foundation
@testable import Agrisense

@MainActor
struct AgrisenseTests {

    @Test func testUserManagerInitialization() async throws {
        let userManager = UserManager()
        #expect(userManager.currentUser == nil)
        #expect(!userManager.isAuthenticated)
    }

    @Test func testAppStateInitialization() async throws {
        // Clear any persisted dark-mode setting from a previous run so the
        // default value (false) is what AppState reads from UserDefaults.
        UserDefaults.standard.removeObject(forKey: "isDarkMode")
        let appState = AppState()
        #expect(!appState.isDarkMode)
    }
}
