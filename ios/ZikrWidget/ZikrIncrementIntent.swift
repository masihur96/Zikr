import AppIntents
import Foundation
import WidgetKit

@available(iOS 17.0, *)
struct ZikrIncrementIntent: AppIntent {
  static var title: LocalizedStringResource = "Increment Zikr Counter"
  static var description = IntentDescription("Adds +1 to the active Zikr and today's total.")

  func perform() async throws -> some IntentResult {
    ZikrWidgetStore.incrementFromWidget()
    WidgetCenter.shared.reloadAllTimelines()
    return .result()
  }
}
