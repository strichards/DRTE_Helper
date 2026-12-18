//
//  AppIntent.swift
//  DRTE_Widget
//
//  Created by Steve on 11/14/26.
//

import WidgetKit
import AppIntents

struct ConfigurationAppIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "Configuration" }
    static var description: IntentDescription { "This is an example widget." }

    // An example configurable parameter.
    @Parameter(title: "Favorite Emoji", default: "😃")
    var favoriteEmoji: String
}






struct RefreshWidgetIntent: AppIntent {
    
    static var title: LocalizedStringResource = "Refresh Widget"

    func perform() async throws -> some IntentResult {
        // 1. Modify or fetch your updated data here (e.g., via App Groups or UserDefaults)

        // 2. Ask WidgetKit to reload the widget timeline
        WidgetCenter.shared.reloadAllTimelines()

        return .result()
    }
}


struct RunMainAppFunctionIntent: AppIntent {
  
     
    static var title: LocalizedStringResource = "Run Main App Function"
    static var openAppWhenRun: Bool = true
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    #if MAIN_APP
 // Automatically retrieves the DataStore instance registered in MyApp.init()
 //   @Dependency
 //   private var dataStore: DataStore
    #endif

    @MainActor
    func perform() async throws -> some IntentResult {
        #if MAIN_APP
    // Safely calls the method on the exact instance your SwiftUI views use
    //    await dataStore.triggerAction()
        await DataStore.shared.triggerAction()
        #endif
        
        return .result()
    }
}

