//
//  BubblConfig.swift
//  Bubbl App
//
//  Created by Richard Omoyele on 24/11/2025.
//


import SwiftUI
import Combine
import Bubbl

@MainActor
final class BubblConfig: ObservableObject {
    static let shared = BubblConfig()

    private let apiKeyDefaultsKey: String = "BubblAPIKey"
    private let envDefaultsKey:String    = "BubblEnvironment"

    @Published var apiKey: String {
        didSet {
            UserDefaults.standard.set(apiKey, forKey: apiKeyDefaultsKey)
        }
    }

    @Published var env: Config.Environment {
        didSet {
            // Config.Environment : String, CaseIterable, Codable
            UserDefaults.standard.set(env.rawValue, forKey: envDefaultsKey)
        }
    }

    /// Simple readiness check – tweak if you want stricter rules
    var hasValidConfig: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private init() {
        // Load saved API key or default to empty
        let savedKey = UserDefaults.standard.string(forKey: apiKeyDefaultsKey) ?? ""

        // Load saved env (string) and map back to Config.Environment
        let savedEnvRaw = UserDefaults.standard.string(forKey: envDefaultsKey)
        let defaultEnv: Config.Environment = .staging

        if let savedEnvRaw,
           let savedEnv = Config.Environment(rawValue: savedEnvRaw) {
            self.env = savedEnv
        } else {
            self.env = defaultEnv
        }

        self.apiKey = savedKey
    }

    func clear() {
        apiKey = ""
        env    = .staging   // or .development if you prefer as the default
    }
}
