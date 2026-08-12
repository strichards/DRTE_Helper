//
//  OBDII_smpleApp.swift
//  OBDII_smple
//
//  Created by Steve on 7/27/26.
//

import SwiftUI

@main
struct OBDII_smpleApp: App {
    @State var settings = AppSettings()
    var body: some Scene {
        WindowGroup {
           
            ContentView()
                .environment(settings)
            
        }
    }
}


