//
//  Sprinter_DTELiveActivity.swift
//  Sprinter DTE
//
//  Created by Steve on 8/7/26.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct Sprinter_DTEAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct Sprinter_DTELiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: Sprinter_DTEAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension Sprinter_DTEAttributes {
    fileprivate static var preview: Sprinter_DTEAttributes {
        Sprinter_DTEAttributes(name: "World")
    }
}

extension Sprinter_DTEAttributes.ContentState {
    fileprivate static var smiley: Sprinter_DTEAttributes.ContentState {
        Sprinter_DTEAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: Sprinter_DTEAttributes.ContentState {
         Sprinter_DTEAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: Sprinter_DTEAttributes.preview) {
   Sprinter_DTELiveActivity()
} contentStates: {
    Sprinter_DTEAttributes.ContentState.smiley
    Sprinter_DTEAttributes.ContentState.starEyes
}
