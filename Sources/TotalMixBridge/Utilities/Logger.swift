//
//  Logger.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import os.log

/// Logging utility for TotalMixBridge
enum Logger {
    private static let subsystem = "com.totalmixbridge"

    static let midi = OSLog(subsystem: subsystem, category: "MIDI")
    static let osc = OSLog(subsystem: subsystem, category: "OSC")
    static let routing = OSLog(subsystem: subsystem, category: "Routing")
    static let state = OSLog(subsystem: subsystem, category: "State")
    static let app = OSLog(subsystem: subsystem, category: "App")

    /// Log a message at the default level
    static func log(_ message: String, category: OSLog = .app) {
        os_log("%{public}@", log: category, type: .default, message)
    }

    /// Log an info message
    static func info(_ message: String, category: OSLog = .app) {
        os_log("%{public}@", log: category, type: .info, message)
    }

    /// Log a debug message
    static func debug(_ message: String, category: OSLog = .app) {
        os_log("%{public}@", log: category, type: .debug, message)
    }

    /// Log an error message
    static func error(_ message: String, category: OSLog = .app) {
        os_log("%{public}@", log: category, type: .error, message)
    }

    /// Log a fault message
    static func fault(_ message: String, category: OSLog = .app) {
        os_log("%{public}@", log: category, type: .fault, message)
    }
}
