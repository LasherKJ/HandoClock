//
//  ClockWidget.swift
//  ClockWidget
//
//  Created by Kevin Lasher on 11/10/26.
//

import WidgetKit
import SwiftUI

struct WidgetLocation: Codable, Identifiable {
    let id: Int
    let name: String
    let timeZone: String
    let color: Int
    let enabled: Bool
}

struct WidgetPayload: Codable {
    let locations: [WidgetLocation]
    let showCurrentLocation: Bool
}

struct Provider: AppIntentTimelineProvider {
    private let suiteName = "group.com.kevinlasher.handoclock"

    private func loadWidgetPayload() -> WidgetPayload? {
        guard
            let defaults = UserDefaults(suiteName: suiteName),
            let json = defaults.string(forKey: "widgetConfig"),
            let data = json.data(using: .utf8)
        else { return nil }
        return try? JSONDecoder().decode(WidgetPayload.self, from: data)
    }

    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), configuration: ConfigurationAppIntent(), payload: nil)
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> SimpleEntry {
        SimpleEntry(date: Date(), configuration: configuration, payload: loadWidgetPayload())
    }
    
    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<SimpleEntry> {
        var entries: [SimpleEntry] = []

        // Generate a timeline consisting of five entries an hour apart, starting from the current date.
        let currentDate = Date()
        for hourOffset in 0 ..< 5 {
            let entryDate = Calendar.current.date(byAdding: .hour, value: hourOffset, to: currentDate)!
            let entry = SimpleEntry(date: entryDate, configuration: configuration, payload: loadWidgetPayload())
            entries.append(entry)
        }

        return Timeline(entries: entries, policy: .atEnd)
    }

//    func relevances() async -> WidgetRelevances<ConfigurationAppIntent> {
//        // Generate a list containing the contexts this widget is relevant in.
//    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let configuration: ConfigurationAppIntent
    let payload: WidgetPayload?
}

struct ClockWidgetEntryView : View {
    var entry: Provider.Entry

    var body: some View {
        VStack {
          if entry.payload == nil {
            Text("Press to open and add locations")
          } else {
            ForEach(entry.payload?.locations.filter { $0.enabled } ?? []) { location in
                Text(location.name)
            }
          }
        }
    }
}

struct ClockWidget: Widget {
    let kind: String = "ClockWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: Provider()) { entry in
            ClockWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
            }
        .supportedFamilies([.systemMedium])
    }
}

extension ConfigurationAppIntent {
    fileprivate static var smiley: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.favoriteEmoji = "😀"
        return intent
    }
    
    fileprivate static var starEyes: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.favoriteEmoji = "🤩"
        return intent
    }
}

#Preview(as: .systemMedium) {
    ClockWidget()
} timeline: {
    SimpleEntry(date: .now, configuration: .smiley, payload: nil)
    SimpleEntry(date: .now, configuration: .starEyes, payload: nil)
}
