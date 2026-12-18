//
//  DRTE_WidgetBundle.swift
//  DRTE_Widget
//
//  Created by Steve on 11/14/26.
//

import WidgetKit
import SwiftUI

@main
struct DRTE_WidgetBundle: WidgetBundle {
//    UserDefaults(suiteName: "group.com.devadu.drte-helper")
    var body: some Widget {
        DRTE_Widget()
    }
}
extension EnvironmentValues {
    @Entry var restartApp: () -> Void = {}
}

//#Preview(as: .systemSmall) {
//    DRTE_Widget()
//} timeline: {
//    DTE_Entry(date: .now, dte_SinceFill: 0.0, dte_SinceReset: 0.0, connectionState: false)
////    SimpleEntry(date: .now.addingTimeInterval(3600), emoji: "🤩")
//}
//

