//
//  Copyright (c) 2026 Steve Richards

//  DRTE_HelperApp.swift
//  DRTE_Helper
//
//  Created by Steve on 7/27/26.
//

import SwiftUI
import SwiftOBD2



@main


struct DRTE_HelperApp: App {
 //   @State var settings = AppSettings()
    
//    @StateObject private var viewModel: ViewModel
//   // var poller: DataPoller
//    var poller: ContentView
//
//    init() {
//        let vm = ViewModel()
//        self._viewModel = StateObject(wrappedValue: vm)
//        self.poller = ContentView()
//    }
//    
//    poller.pollerTask?.cancel()
//    viewModel.stopPolling()
//    viewModel.stopConnection()
//    
//    
    @State                                  private var appRestartID            = UUID()
    @AppStorage("autoResumeOBDII")                  var autoResumeOBDII: Bool   = false
    @AppStorage("fueltankSizeOEM")          private var fueltankSizeOEM: Double = 24.5
    @AppStorage("fueltankSize")             private var fueltankSize:    Double = 40.0
    @AppStorage("pollingInterval")          private var pollingInterval: Int    = 5
    @AppStorage("firstTimeInitialized")     private var firstTimeInitialized: Bool   = false

    //  let bleManager = BLEManager()
    // init() {
    //   let BLEManager = BLEManager()
    //   self.BLEManager = BLEManager
    //    }
    
    init() {
      //  if !autoResumeOBDII {
            SetFromUserRestore(autoResumeOBDII) // do whether true or false
      //  }
        if !firstTimeInitialized {
            fueltankSize          = 40.0
            fueltankSizeOEM       = 24.5
            pollingInterval       = 1
            firstTimeInitialized  = true
            }
        }

     
    
    
    var body: some Scene {
        WindowGroup {
            
            ContentView()
                .id(appRestartID)               // Attach the ID here
                .environment(\.restartApp) {
                    appRestartID = UUID()        // Trigger a restart by generating a new UUID
                }
                .environmentObject(ViewModel())
            
        }
    }
}

// MARK:  - Take will Restore switch from user (default to true)
 public func SetFromUserRestore(_ setLocalBool: Bool  ) {
    obdDebug(" === Trace === In DRTE_HelperApp func  SetFromUserRestore")
    useRestoreKey =  false
    if setLocalBool {
        // this code runs only if boolean == true
        useRestoreKey = true
       }
    obdDebug("SetFromUserRestore setting: \(setLocalBool) => \(useRestoreKey) ")
  }

// Define a custom EnvironmentKey to trigger it anywhere in the app
struct RestartAppKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var restartApp: () -> Void {
        get { self[RestartAppKey.self] }
        set { self[RestartAppKey.self] = newValue }
       
    }
}
