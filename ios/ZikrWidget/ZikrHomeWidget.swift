import AppIntents
import SwiftUI
import WidgetKit

struct ZikrWidgetEntry: TimelineEntry {
  let date: Date
  let state: ZikrWidgetState
}

struct ZikrWidgetProvider: TimelineProvider {
  func placeholder(in context: Context) -> ZikrWidgetEntry {
    ZikrWidgetEntry(date: Date(), state: ZikrWidgetStore.loadDisplayState())
  }

  func getSnapshot(in context: Context, completion: @escaping (ZikrWidgetEntry) -> Void) {
    completion(ZikrWidgetEntry(date: Date(), state: ZikrWidgetStore.loadDisplayState()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ZikrWidgetEntry>) -> Void) {
    let now = Date()
    let entry = ZikrWidgetEntry(date: now, state: ZikrWidgetStore.loadDisplayState())
    let cal = Calendar.current
    let nextMidnight = cal.nextDate(
      after: now,
      matching: DateComponents(hour: 0, minute: 0, second: 5),
      matchingPolicy: .nextTime
    ) ?? cal.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
    completion(Timeline(entries: [entry], policy: .after(nextMidnight)))
  }
}

struct ZikrHomeWidgetEntryView: View {
  @Environment(\.widgetFamily) private var family
  let entry: ZikrWidgetEntry

  private var state: ZikrWidgetState { entry.state }

  private var bgColor: Color {
    if state.isOledMode {
      return Color.black
    }
    if state.isDarkMode {
      return Color(red: 0.11, green: 0.11, blue: 0.11)
    }
    return Color(red: 0.98, green: 0.98, blue: 0.98)
  }

  private var primaryTextColor: Color {
    (state.isDarkMode || state.isOledMode)
      ? Color(red: 0.96, green: 0.96, blue: 0.96)
      : Color(red: 0.07, green: 0.07, blue: 0.07)
  }

  private var mutedTextColor: Color {
    (state.isDarkMode || state.isOledMode)
      ? Color(red: 0.66, green: 0.66, blue: 0.66)
      : Color(red: 0.40, green: 0.40, blue: 0.40)
  }

  private var buttonBgColor: Color {
    if state.isOledMode {
      return Color(red: 0.92, green: 0.92, blue: 0.92)
    }
    if state.isDarkMode {
      return Color(red: 0.89, green: 0.89, blue: 0.89)
    }
    return Color(red: 0.12, green: 0.12, blue: 0.12)
  }

  private var buttonTextColor: Color {
    (state.isDarkMode || state.isOledMode)
      ? Color(red: 0.07, green: 0.07, blue: 0.07)
      : Color.white
  }

  private var todayText: String {
    let val = ZikrWidgetStore.localizeDigits("\(state.todayTotal)", useBengali: state.useBengaliDigits)
    return state.isEnglish ? "Today: \(val)" : "আজকে: \(val)"
  }

  private var streakText: String {
    let val = ZikrWidgetStore.localizeDigits("\(state.streakDays)", useBengali: state.useBengaliDigits)
    return state.isEnglish ? "Streak: \(val)d" : "স্ট্রিক: \(val) দিন"
  }

  private var progressText: String {
    let cur = ZikrWidgetStore.localizeDigits("\(state.activeCount)", useBengali: state.useBengaliDigits)
    let tgt = ZikrWidgetStore.localizeDigits("\(state.activeTarget)", useBengali: state.useBengaliDigits)
    return "\(cur) / \(tgt)"
  }

  private var plusOneLabel: String {
    "+\(ZikrWidgetStore.localizeDigits("1", useBengali: state.useBengaliDigits))"
  }

  @ViewBuilder
  private var incrementButton: some View {
    #if compiler(>=5.9)
    if #available(iOS 17.0, *) {
      Button(intent: ZikrIncrementIntent()) {
        plusOneButtonFace
      }
      .buttonStyle(.plain)
    } else {
      plusOneButtonFace
    }
    #else
    plusOneButtonFace
    #endif
  }

  private var plusOneButtonFace: some View {
    Text(plusOneLabel)
      .font(.system(size: family == .systemSmall ? 16 : 20, weight: .bold))
      .foregroundColor(buttonTextColor)
      .frame(
        width: family == .systemSmall ? 46 : 56,
        height: family == .systemSmall ? 42 : 56
      )
      .background(
        RoundedRectangle(cornerRadius: 15, style: .continuous)
          .fill(buttonBgColor)
      )
  }

  var body: some View {
    Group {
      if family == .systemSmall {
        VStack(alignment: .leading, spacing: 6) {
          HStack {
            Text(todayText)
              .font(.system(size: 11, weight: .semibold))
              .foregroundColor(mutedTextColor)
              .lineLimit(1)
            Spacer(minLength: 4)
            Text(streakText)
              .font(.system(size: 11, weight: .medium))
              .foregroundColor(mutedTextColor)
              .lineLimit(1)
          }

          Text(state.activeTitle)
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(primaryTextColor)
            .lineLimit(2)

          Spacer(minLength: 2)

          HStack(alignment: .center) {
            Text(progressText)
              .font(.system(size: 13, weight: .bold))
              .foregroundColor(mutedTextColor)
              .lineLimit(1)
            Spacer()
            incrementButton
          }
        }
        .padding(12)
      } else {
        HStack(spacing: 12) {
          VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
              Text(todayText)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(mutedTextColor)
              Text("·")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(mutedTextColor)
              Text(streakText)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(mutedTextColor)
            }
            .lineLimit(1)

            Text(state.activeTitle)
              .font(.system(size: 17, weight: .bold))
              .foregroundColor(primaryTextColor)
              .lineLimit(1)

            Text(progressText)
              .font(.system(size: 14, weight: .semibold))
              .foregroundColor(mutedTextColor)
              .lineLimit(1)
          }
          Spacer(minLength: 8)
          incrementButton
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
      }
    }
    .modifier(ZikrWidgetBackgroundModifier(backgroundColor: bgColor))
  }
}

private struct ZikrWidgetBackgroundModifier: ViewModifier {
  let backgroundColor: Color

  func body(content: Content) -> some View {
    #if compiler(>=5.9)
    if #available(iOS 17.0, *) {
      content.containerBackground(for: .widget) {
        backgroundColor
      }
    } else {
      content.background(backgroundColor)
    }
    #else
    content.background(backgroundColor)
    #endif
  }
}

struct ZikrHomeWidget: Widget {
  let kind: String = "ZikrHomeWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: ZikrWidgetProvider()) { entry in
      ZikrHomeWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("Zikr Counter")
    .description("Today's Zikr total, current streak, active Zikr, and +1 button.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

@main
struct ZikrWidgetBundle: WidgetBundle {
  var body: some Widget {
    ZikrHomeWidget()
  }
}
