import Foundation

struct ZikrWidgetPendingDelta: Codable {
  var dateKey: String
  var delta: Int
  var zikrKey: String
  var comboKey: String?
}

struct ZikrWidgetState {
  var activeZikrKey: String
  var activeComboKey: String?
  var activeTitle: String
  var activeCount: Int
  var activeTarget: Int
  var todayTotal: Int
  var todayDateKey: String
  var streakDays: Int
  var streakIfTodayZero: Int
  var isDarkMode: Bool
  var isOledMode: Bool
  var useBengaliDigits: Bool
  var isEnglish: Bool
}

enum ZikrWidgetStore {
  static let appGroupId = "group.com.example.zikr.shared"

  private enum Keys {
    static let activeZikrKey = "activeZikrKey"
    static let activeComboKey = "activeComboKey"
    static let activeTitle = "activeTitle"
    static let activeCount = "activeCount"
    static let activeTarget = "activeTarget"
    static let todayTotal = "todayTotal"
    static let todayDateKey = "todayDateKey"
    static let streakDays = "streakDays"
    static let streakIfTodayZero = "streakIfTodayZero"
    static let isDarkMode = "isDarkMode"
    static let isOledMode = "isOledMode"
    static let useBengaliDigits = "useBengaliDigits"
    static let isEnglish = "isEnglish"
    static let pendingDeltas = "pendingDeltas"
  }

  private static let lock = NSLock()
  private static let bnDigits = ["০", "১", "২", "৩", "৪", "৫", "৬", "৭", "৮", "৯"]

  private static func defaults() -> UserDefaults {
    UserDefaults(suiteName: appGroupId) ?? .standard
  }

  static func dateKey(for date: Date) -> String {
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "en_US_POSIX")
    fmt.dateFormat = "yyyy-MM-dd"
    return fmt.string(from: date)
  }

  static func todayDateKey() -> String {
    dateKey(for: Date())
  }

  static func yesterdayDateKey() -> String {
    let cal = Calendar.current
    let yesterday = cal.date(byAdding: .day, value: -1, to: Date()) ?? Date()
    return dateKey(for: yesterday)
  }

  static func localizeDigits(_ input: String, useBengali: Bool) -> String {
    guard useBengali else { return input }
    var out = ""
    out.reserveCapacity(input.count)
    for scalar in input.unicodeScalars {
      if scalar.value >= 48 && scalar.value <= 57 {
        out += bnDigits[Int(scalar.value - 48)]
      } else {
        out.unicodeScalars.append(scalar)
      }
    }
    return out
  }

  static func loadDisplayState() -> ZikrWidgetState {
    lock.lock()
    defer { lock.unlock() }

    let ud = defaults()
    let isEnglish = ud.object(forKey: Keys.isEnglish) as? Bool ?? false
    let useBengali = ud.object(forKey: Keys.useBengaliDigits) as? Bool ?? true
    let defaultTitle = isEnglish ? "SubhanAllah" : "সুবহানাল্লাহ"

    let activeZikrKey = ud.string(forKey: Keys.activeZikrKey) ?? "subhanallah"
    let activeComboKey = ud.string(forKey: Keys.activeComboKey)
    let activeTitle = ud.string(forKey: Keys.activeTitle) ?? defaultTitle
    let activeCount = ud.integer(forKey: Keys.activeCount)
    let rawTarget = ud.integer(forKey: Keys.activeTarget)
    let activeTarget = rawTarget > 0 ? rawTarget : 33

    let nowKey = todayDateKey()
    let yestKey = yesterdayDateKey()
    let storedDate = ud.string(forKey: Keys.todayDateKey) ?? ""
    var todayTotal = ud.integer(forKey: Keys.todayTotal)
    var streakDays = ud.integer(forKey: Keys.streakDays)
    var streakIfZero = ud.integer(forKey: Keys.streakIfTodayZero)

    if !storedDate.isEmpty && storedDate != nowKey {
      streakIfZero = (storedDate == yestKey && todayTotal > 0) ? streakDays : 0
      streakDays = streakIfZero
      todayTotal = 0
    }

    return ZikrWidgetState(
      activeZikrKey: activeZikrKey,
      activeComboKey: (activeComboKey?.isEmpty == false) ? activeComboKey : nil,
      activeTitle: activeTitle.isEmpty ? defaultTitle : activeTitle,
      activeCount: activeCount,
      activeTarget: activeTarget,
      todayTotal: todayTotal,
      todayDateKey: nowKey,
      streakDays: streakDays,
      streakIfTodayZero: streakIfZero,
      isDarkMode: ud.bool(forKey: Keys.isDarkMode),
      isOledMode: ud.bool(forKey: Keys.isOledMode),
      useBengaliDigits: useBengali,
      isEnglish: isEnglish
    )
  }

  static func incrementFromWidget() {
    lock.lock()
    defer { lock.unlock() }

    let ud = defaults()
    let nowKey = todayDateKey()
    let yestKey = yesterdayDateKey()
    let storedDate = ud.string(forKey: Keys.todayDateKey) ?? ""
    let activeZikrKey = ud.string(forKey: Keys.activeZikrKey) ?? "subhanallah"
    let rawCombo = ud.string(forKey: Keys.activeComboKey)
    let activeComboKey = (rawCombo?.isEmpty == false) ? rawCombo : nil

    var activeCount = ud.integer(forKey: Keys.activeCount)
    var todayTotal = ud.integer(forKey: Keys.todayTotal)
    var streakDays = ud.integer(forKey: Keys.streakDays)
    var streakIfZero = ud.integer(forKey: Keys.streakIfTodayZero)

    if !storedDate.isEmpty && storedDate != nowKey {
      streakIfZero = (storedDate == yestKey && todayTotal > 0) ? streakDays : 0
      todayTotal = 0
    }

    todayTotal += 1
    activeCount += 1
    streakDays = streakIfZero + 1

    var pending: [ZikrWidgetPendingDelta] = []
    if let raw = ud.string(forKey: Keys.pendingDeltas),
       let data = raw.data(using: .utf8),
       let decoded = try? JSONDecoder().decode([ZikrWidgetPendingDelta].self, from: data) {
      pending = decoded
    }

    if let idx = pending.firstIndex(where: {
      $0.dateKey == nowKey &&
      $0.zikrKey == activeZikrKey &&
      $0.comboKey == activeComboKey
    }) {
      pending[idx].delta += 1
    } else {
      pending.append(
        ZikrWidgetPendingDelta(
          dateKey: nowKey,
          delta: 1,
          zikrKey: activeZikrKey,
          comboKey: activeComboKey
        )
      )
    }

    ud.set(nowKey, forKey: Keys.todayDateKey)
    ud.set(todayTotal, forKey: Keys.todayTotal)
    ud.set(activeCount, forKey: Keys.activeCount)
    ud.set(streakDays, forKey: Keys.streakDays)
    ud.set(streakIfZero, forKey: Keys.streakIfTodayZero)
    if let encoded = try? JSONEncoder().encode(pending),
       let jsonStr = String(data: encoded, encoding: .utf8) {
      ud.set(jsonStr, forKey: Keys.pendingDeltas)
    }
    ud.synchronize()
  }
}
