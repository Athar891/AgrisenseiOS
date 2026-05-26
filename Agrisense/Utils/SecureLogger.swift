//
//  SecureLogger.swift
//  Agrisense
//
//  Created by Security Audit on 26/05/26.
//

import Foundation
import OSLog

enum SecureLogger {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Agrisense",
        category: "Security"
    )

    static func error(_ message: String, error: Error? = nil) {
        if let error = error {
            logger.error("\(message, privacy: .public) \(String(describing: error), privacy: .private)")
        } else {
            logger.error("\(message, privacy: .public)")
        }
    }
}
