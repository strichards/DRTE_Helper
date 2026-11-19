//
//  SharedDefaults.swift
//  DRTE_Helper
//
//  Created by Steve on 11/15/26.
//


import Foundation

enum SharedDefaults {
    static let suiteName = "group.com.devadu.drte-helper"

    static var suite: UserDefaults {
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            fatalError("Failed to load UserDefaults for App Group: \(suiteName)")
        }
        return defaults
    }
    
    // Optional: Centralize your keys to prevent typos
    enum Keys {
        static let distanceSinceFill  = "distanceSinceFill"
        static let distanceSinceReset = "distanceSinceReset"
        static let connectionState    = "connectionState"
        static let connStateChgd        = "connStateChgd"
     //   static let itemCount = "itemCount"
    }
}


