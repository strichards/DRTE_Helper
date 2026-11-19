//
//  DRTE_Widget.swift
//  DRTE_Widget
//
//  Created by Steve on 11/14/26.
//

import WidgetKit
import SwiftUI
import AppIntents



struct DTE_Entry: TimelineEntry {
    let date: Date
    let dte_SinceFill: Double
    let dte_SinceReset:  Double
    let connectionState: Bool
}

struct Provider: AppIntentTimelineProvider {
    
    func placeholder(in context: Context) -> DTE_Entry {
        DTE_Entry(date: .now, dte_SinceFill: 0.0, dte_SinceReset: 0.0, connectionState: false)
        
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> DTE_Entry {
        let dte_SinceFill = SharedDefaults.suite.double(forKey: SharedDefaults.Keys.distanceSinceFill)
        let dte_SinceReset = SharedDefaults.suite.double(forKey: SharedDefaults.Keys.distanceSinceReset) // Replace with your actual key
        let connectionState = SharedDefaults.suite.bool(forKey: SharedDefaults.Keys.connectionState) // Replace with your actual key
        
        return DTE_Entry(date: .now, dte_SinceFill: dte_SinceFill, dte_SinceReset: dte_SinceReset, connectionState: connectionState)
    }

    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<DTE_Entry> {
        
        let startDate = Date.now
        let tenMinutesLater = startDate.addingTimeInterval(10 * 60) // 600 seconds
        
        let dte_SinceFill  = SharedDefaults.suite.double(forKey: SharedDefaults.Keys.distanceSinceFill)
        let dte_SinceReset = SharedDefaults.suite.double(forKey: SharedDefaults.Keys.distanceSinceReset) // Replace with your actual key
        let connectionState = SharedDefaults.suite.bool(forKey: SharedDefaults.Keys.connectionState)
        
        let entry = DTE_Entry(date: .now, dte_SinceFill: dte_SinceFill, dte_SinceReset: dte_SinceReset, connectionState: connectionState)
     //   return Timeline(entries: [entry], policy: .atEnd)
        return Timeline(entries: [entry], policy: .after(tenMinutesLater))
    }


    
}



struct DRTE_WidgetEntryView : View {
    var entry: Provider.Entry
    
    @State  private var stopConnectionText  = "DisConnect"
    @State  private var startConnectionText = " Connect "
    
    let isConnected: Bool = false
    let startDate = Date.now
    
    var body: some View {
        
        VStack {
            
         //   Text("Updated Data Here")
            
            
            if entry.dte_SinceReset != 999.99 {
                if entry.connectionState {
                    Text(" Connected ")
                        .font(.caption)
                   // Text("Time: \(startDate.formatted(.dateTime.minute(.twoDigits).second(.twoDigits))) ")
                    Text("Time: \(startDate.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))) ")
                        .font(.system(size: 8))}
                else {
                    Text(" Not Connected ")
                        .font(.caption)
                    Text("Time: \(startDate.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))) ")
                        .font(.system(size: 8))}
            }
            
            Spacer()
            
            if entry.dte_SinceReset == 999.99 {
                Text(" DRTE Manual Entry: ")
                    .bold()
                    .font(.system(size: 14))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)}
            else {
                Text(" DRTE Since Fill: ")
                    .bold()
                    .font(.system(size: 14))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            
            
            Text("\(entry.dte_SinceFill,  format: .number.precision(.fractionLength(2)))  ")
                .bold()
            //  .foregroundStyle(.black)
            
            Spacer()
            
            if entry.dte_SinceReset != 999.99 {  // using Simple interface
                Text("DRTE Since Reset:")
                    .bold()
                    .font(.system(size: 14))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                
                Text("\(entry.dte_SinceReset,  format: .number.precision(.fractionLength(2)))  ")
                    .bold()
            }
            
            Spacer()
            
            HStack {
                
                Button(intent: RefreshWidgetIntent()) {
                    Image(systemName: "arrow.clockwise")
                    // Text("Refresh")
                        .buttonStyle(.plain)
                        .controlSize(.mini)
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.secondary)
                    
                    //      .padding(6)
                    //      .background(.ultraThinMaterial, in: Circle())
                    
                }
                if entry.dte_SinceReset != 999.99 {
                    HStack {
                        //          Button(intent: PerformActionIntent()) {
                        Button(intent: RunMainAppFunctionIntent()) {
                            Text(entry.connectionState ? stopConnectionText : startConnectionText )
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.bordered)
                        .font(.system(size: 8, weight: .bold))
                        //   .font(.caption)
                    }
                }
              //  Spacer()
            }
            
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct DRTE_Widget: Widget {
    let kind: String = "DRTE_Widget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: Provider()) { entry in
            DRTE_WidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

//extension ConfigurationAppIntent {
//    fileprivate static var smiley: ConfigurationAppIntent {
//        let intent = ConfigurationAppIntent()
//        intent.favoriteEmoji = "😀"
//        return intent
//    }
//    
//    fileprivate static var starEyes: ConfigurationAppIntent {
//        let intent = ConfigurationAppIntent()
//        intent.favoriteEmoji = "🤩"
//        return intent
//    }
//}

//#Preview(as: .systemSmall) {
//    
//    
//    DRTE_Widget()
//}
//  timeline: {
//      DTE_Entry(date: .now, dte_SinceFill: 0.1, dte_SinceReset: 0.2)
// }

//struct MyWidgetEntryView: View {
//    var body: some View {
//        VStack {
//            Button(intent: RunMainAppFunctionIntent()) {
//                Label("Run Function", systemImage: "bolt.fill")
//            }
//            .buttonStyle(.borderedProminent)
//        }
//        .containerBackground(.fill.tertiary, for: .widget)
//    }
//}
