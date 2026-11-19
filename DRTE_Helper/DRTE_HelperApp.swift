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
import Foundation
import AppIntents




@main
struct DRTE_HelperApp: App {
    @State private var appRestartID = UUID()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .id(appRestartID)
                .environment(\.restartApp, { appRestartID = UUID() })
                .environment(ViewModel.shared)
                .onAppear {
                    initializeAppIfNeeded()
                }
        }
    }

    private func initializeAppIfNeeded() {
        let vm = ViewModel.shared
        let savedAutoResume = vm.autoResumeOBDII
        SetFromUserRestore(savedAutoResume)

        if !vm.firstTimeInitialized {
            vm.fueltankSize = 40.0
            vm.fueltankSizeOEM = 24.5
            vm.pollingInterval = 1
            vm.useAlgorithm1 = false
            vm.firstTimeInitialized = true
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



extension EnvironmentValues {
    @Entry var restartApp: () -> Void = {}
}


//struct MyApp: App {
//    @State private var dataStore: DataStore
//   
//    init() {
//        // Register the shared instance with AppIntents before any intent runs
//        let store = DataStore()
//        _dataStore = State(initialValue: store)
//        AppDependencyManager.shared.add(dependency: store)
//    }
//
//    var body: some Scene {
//        WindowGroup {
//            ContentView()
//                .environment(ViewModel.shared)
//                .environment(DataStore.shared)
//        }
//    }
//}


