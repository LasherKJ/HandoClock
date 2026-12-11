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
      if let payload = entry.payload {
        ClockWidgetContent (
          date: entry.date,
          locations: payload.locations.filter { $0.enabled },
          showCurrentLocation: payload.showCurrentLocation
        )
      } else {
        Text("Press to open and add locations")
      }
    }
}

struct MinuteHand: View {
  let date: Date
  
  private var angle: Double {
    let minute = Calendar.current.component(.minute, from: date)
    return Double(minute * 6)
  }
  
  var body: some View {
    GeometryReader { geo in
      let size = min(geo.size.width, geo.size.height)
      let length = size * 0.42
      
      Capsule()
        .fill(.primary)
        .frame(width: 2, height: length)
        .offset(y: -length / 2)
        .rotationEffect(.degrees(angle))
        .frame(width: size, height: size)
        .position(x: geo.size.width / 2, y: geo.size.height / 2)
    }
    .aspectRatio(1, contentMode: .fit)
  }
}

struct HourHand: View {
  let date: Date
  let timeZone: TimeZone
  var color: String? = nil
  
  private var angle:Double {
    var calendar = Calendar.current
    calendar.timeZone = timeZone
    let time = calendar.dateComponents([.hour, .minute], from: date)
    return Double ((time.hour ?? 0) % 12) * 30 + Double(time.minute ?? 0) * 0.5
  }
  
  var body: some View {
    GeometryReader { geo in
      let size = min(geo.size.width, geo.size.height)
      let length = size * 0.3
      
      Capsule()
        .fill(color.map { Color(hex: $0) } ?? Color.primary)
        .frame(width: 3, height: length)
        .offset(y: -length / 2)
        .rotationEffect(.degrees(angle))
        .frame(width: size, height: size)
        .position(x: geo.size.width / 2, y:geo.size.height / 2)
      }
      .aspectRatio(1, contentMode: .fit)
  }
}

struct ClockFace: View {
  var body: some View {
    GeometryReader { geo in
      let size = min(geo.size.width, geo.size.height)
      
      ZStack {
        Circle()
          .stroke(lineWidth: 2)
        ForEach(0..<12) { i in
          let isMajor = i % 3 == 0
          let tickHeight = size * (isMajor ? 0.10 : 0.06)
          
          Capsule()
            .frame (width: isMajor ? 2.5 : 1, height: tickHeight)
            .offset(y: -size / 2 + tickHeight / 2 + 4)
            .rotationEffect(.degrees(Double(i) * 30))
        }
      }
      .frame(width: size, height: size)
      .position(x: geo.size.width / 2, y: geo.size.height / 2)
    }
    .aspectRatio(1, contentMode: .fit)
  }
}

struct ClockWidgetContent: View {
  let date: Date
  let locations: [WidgetLocation]
  let showCurrentLocation: Bool
  
  private func timeZone(for location: WidgetLocation) -> TimeZone {
    TimeZone(identifier: location.timeZone) ?? .current
  }
  private let handColors: [String] = [  "#E63946", // Red
  "#F77F00", // Orange
  "#F2C14E", // Gold
  "#2A9D8F", // Teal
  "#00A896", // Emerald
  "#2D7DD2", // Blue
  "#4361EE", // Indigo
  "#7209B7", // Purple
  "#B5179E", // Magenta
  "#D62828", // Crimson
  "#6A994E", // Green
  "#9C6644", // Brown
];
  
  var body: some View {
    HStack(spacing: 12) {
      ZStack {
        ClockFace()
        ForEach(Array(locations.enumerated()), id: \.element.id) { index, location in
          HourHand(
            date: date,
            timeZone: timeZone(for: location),
            color: handColors[location.color]
          )
        }
        if showCurrentLocation {
          HourHand(date: date, timeZone: .current)
        }
        MinuteHand(date: date)
      }
      VStack(alignment: .leading) {
        ForEach(locations) { location in
          Text("\(location.name)")
            .font(.caption)
            .lineLimit(1)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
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
