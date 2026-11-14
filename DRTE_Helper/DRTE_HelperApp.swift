//
//  Copyright (c) 2026 Steve Richards

//  DRTE_HelperApp.swift
//  DRTE_Helper
//
//  Created by Steve on 7/27/26.
//

import SwiftUI
import SwiftOBD2
import Observation

@main
struct DRTE_HelperApp: App {
    // 1. Initialize your @Observable ViewModel as @State at the root of the app
    @State private var viewModel = ViewModel()
    @State private var appRestartID = UUID()

    // 2. Use @AppStorage directly; the default values here automatically apply on first launch
    @AppStorage("autoResumeOBDII") private var autoResumeOBDII: Bool = false
    @AppStorage("useAlgorithm1")   private var useAlgorithm1:   Bool = true
    @AppStorage("fueltankSizeOEM") private var fueltankSizeOEM: Double = 24.5
    @AppStorage("fueltankSize")    private var fueltankSize:    Double = 40.0
    @AppStorage("pollingInterval") private var pollingInterval: Int = 1

    init() {
        // Read UserDefaults directly in init() rather than mutating @AppStorage wrappers
        let savedAutoResume = UserDefaults.standard.bool(forKey: "autoResumeOBDII")
        SetFromUserRestore(savedAutoResume)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .id(appRestartID)
                .environment(\.restartApp) {
                    appRestartID = UUID()
                }
                // 3. Inject @Observable classes using .environment(), NOT .environmentObject()
                .environment(viewModel)
        }
    }
}

// MARK: - Helper Functions & Environment Keys

public func SetFromUserRestore(_ setLocalBool: Bool) {
    obdDebug(" === Trace === In DRTE_HelperApp func SetFromUserRestore")
    // Note: Ensure `useRestoreKey` is declared globally or passed into your ViewModel
    useRestoreKey = setLocalBool
    obdDebug("SetFromUserRestore setting: \(setLocalBool) => \(useRestoreKey)")
}

struct RestartAppKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var restartApp: () -> Void {
        get { self[RestartAppKey.self] }
        set { self[RestartAppKey.self] = newValue }
    }
}
