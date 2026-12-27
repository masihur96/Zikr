/// Clean bilingual string lookup (`AppLanguage.bn` / `AppLanguage.en`).
class AppStrings {
  const AppStrings({required this.isEnglish});

  static const AppStrings bn = AppStrings(isEnglish: false);
  static const AppStrings en = AppStrings(isEnglish: true);

  final bool isEnglish;

  // Navigation & TopBar
  String get navCounter => isEnglish ? 'Counter' : 'কাউন্টার';
  String get navReports => isEnglish ? 'Reports' : 'হিসাব';
  String get navFocus => isEnglish ? 'Focus' : 'ফোকাস';
  String get guestBannerText => isEnglish
      ? 'Counts are saved on this device only. Create an account to back up locally.'
      : 'হিসাব শুধু এই ডিভাইসে আছে। সবসময় সেভ রাখতে অ্যাকাউন্ট খুলুন।';
  String get openAccountBtn => isEnglish ? 'Sign Up' : 'অ্যাকাউন্ট খুলুন';
  String get undo => isEnglish ? 'Undo' : 'ফিরিয়ে আনুন';
  String get alarmTooltip => isEnglish ? 'Zikr Alarms' : 'জিকির অ্যালার্ম';
  String get settingsTooltip =>
      isEnglish ? 'Profile & Settings' : 'প্রোফাইল ও সেটিংস';
  String get closeTooltip => isEnglish ? 'Close' : 'বন্ধ করুন';
  String snoozeMinutesBtn(String mins) =>
      isEnglish ? 'Snooze ($mins min)' : 'স্নুজ ($mins মিঃ)';

  // Theme tooltips
  String themeTooltipLight() => isEnglish
      ? 'Theme: Light (tap to switch to Dark)'
      : 'থিম: সাদা (বদলাতে ট্যাপ করুন)';
  String themeTooltipDark() => isEnglish
      ? 'Theme: Dark (tap to switch to OLED #000000)'
      : 'থিম: কালো (OLED মোডে যেতে ট্যাপ করুন)';
  String themeTooltipOled() => isEnglish
      ? 'Theme: OLED #000000 (tap to switch to Light)'
      : 'থিম: OLED #000000 (সাদা মোডে ফিরে যান)';

  // Counter & Zikr Card
  String get today => isEnglish ? 'Today' : 'আজকে';
  String get todayShort => isEnglish ? 'Today' : 'আজ';
  String get thisWeek => isEnglish ? 'This Week' : 'এই সপ্তাহে';
  String get thisWeekTab => isEnglish ? 'This Week' : 'এই সপ্তাহ';
  String get lastWeekTab => isEnglish ? 'Last Week' : 'গত সপ্তাহ';
  String get thisMonthTab => isEnglish ? 'This Month' : 'এই মাস';
  String get allTimeTab => isEnglish ? 'All Time' : 'সব সময়';
  String get totalLabel => isEnglish ? 'Total' : 'মোট';
  String get tapPrompt => isEnglish ? 'Tap to count' : 'ট্যাপ করুন';
  String get tapSemantics => isEnglish ? 'Tap to increment' : 'ট্যাপ করে গুনুন';
  String get tasbihSemantics =>
      isEnglish ? 'Tasbih bead counter' : 'তাসবিহ দানা কাউন্টার';
  String get addCountBtn => isEnglish ? '+ Count' : '+ সংখ্যা';
  String get minusOneTooltip => isEnglish ? 'Subtract 1' : 'এক কমান';
  String get setCompleted => isEnglish ? 'Set completed!' : 'সেট সম্পন্ন!';
  String stepProgress(String idx, String total, String rem) => isEnglish
      ? 'Step $idx/$total · $rem left'
      : 'ধাপ $idx/$total · বাকি $rem';
  String targetSummary(String target) =>
      isEnglish ? 'Target: $target' : 'টার্গেট: $target';
  String setSummary(String done, String total) =>
      isEnglish ? 'Set: $done/$total' : 'সেট: $done/$total';
  String setPrefix(String name) => isEnglish ? 'Set: $name' : 'সেট: $name';
  String roundLabel(String count) =>
      isEnglish ? 'Round: $count' : 'রাউন্ড: $count';
  String get resetRoundBtn => isEnglish ? 'Reset round' : 'রাউন্ড জিরো';
  String get changeTargetBtn =>
      isEnglish ? 'Change target' : 'টার্গেট বদলান';
  String stepLabel(String idx, String total) =>
      isEnglish ? 'Step: $idx/$total' : 'ধাপ: $idx/$total';
  String get restartSetBtn => isEnglish ? 'Restart' : 'আবার শুরু';
  String get listSetBtn => isEnglish ? 'Zikr sets' : 'সেট তালিকা';
  String get editSetBtn => isEnglish ? 'Edit set' : 'সেট এডিট';
  String get pinFavoriteTooltip =>
      isEnglish ? 'Pin as Favourite' : 'Favourite পিন করুন';
  String get unpinFavoriteTooltip =>
      isEnglish ? 'Remove from Favourite' : 'Favourite থেকে সরান';
  String virtueLine(String text) =>
      isEnglish ? 'Virtue: $text' : 'ফজিলত: $text';
  String get focusScreenSemantics =>
      isEnglish ? 'Focus counter' : 'ফোকাস কাউন্টার';
  String get backToMainTooltip =>
      isEnglish ? 'Back to counter' : 'মূল স্ক্রিনে ফিরুন';
  String volumePillActive(bool withDown) => isEnglish
      ? 'Volume Counting ON (${withDown ? 'Up / Down' : 'Up'}) · Tap to stop'
      : 'ভলিউম গণনা চালু (${withDown ? 'Up / Down' : 'Up'}) · বন্ধ করতে ট্যাপ';
  String volumeFocusPill(bool active, bool withDown) => active
      ? (isEnglish
          ? 'Volume Counting ON (${withDown ? 'Up / Down' : 'Up'})'
          : 'ভলিউম গণনা চালু (${withDown ? 'Up / Down' : 'Up'})')
      : (isEnglish
          ? 'Volume Button Counting (Eyes-Free)'
          : 'ভলিউম বাটনে গণনা (Eyes-Free)');
  String get vibrationOnTooltip => isEnglish
      ? 'Vibration ON (tap to mute)'
      : 'ভাইব্রেশন চালু (বন্ধ করতে ট্যাপ করুন)';
  String get vibrationOffTooltip => isEnglish
      ? 'Vibration OFF (tap to enable)'
      : 'ভাইব্রেশন বন্ধ (চালু করতে ট্যাপ করুন)';

  // Settings Sheet
  String get settingsTitle => isEnglish ? 'Settings' : 'সেটিংস';
  String get guestUser => isEnglish ? 'Guest User' : 'গেস্ট ইউজার';
  String get offlineDeviceSubtitle => isEnglish
      ? 'Data saved offline on this device'
      : 'ডাটা এই ডিভাইসে অফলাইনে সেভ হচ্ছে';
  String get loginSignupBtn => isEnglish ? 'Sign In / Sign Up' : 'লগইন / সাইনআপ';
  String get logoutBtn => isEnglish ? 'Sign Out' : 'লগআউট';
  String get counterStyleSection =>
      isEnglish ? 'Counter Style' : 'কাউন্টার স্টাইল';
  String get howToCountTitle =>
      isEnglish ? 'How would you like to count?' : 'কোনভাবে গুনতে চান?';
  String get switchAnytimeSubtitle =>
      isEnglish ? 'You can switch anytime' : 'যেকোনো সময় বদলে নিতে পারবেন';
  String get tapCircleTitle => isEnglish ? 'Tap Circle' : 'ট্যাপ সার্কেল';
  String get tapCircleSubtitle => isEnglish ? 'Large tap ring' : 'বড় গোল বাটন';
  String get tasbihBeadTitle => isEnglish ? 'Tasbih Beads' : 'তাসবিহ দানা';
  String get tasbihBeadSubtitle =>
      isEnglish ? 'Slide beads by hand' : 'হাতে স্লাইড করে';
  String get tasbihSlideDirLabel =>
      isEnglish ? 'Tasbih slide direction' : 'তাসবিহ স্লাইডের দিক';
  String get slideDownLabel => isEnglish ? 'Down ↓' : 'নিচে ↓';
  String get slideUpLabel => isEnglish ? 'Up ↑' : 'উপরে ↑';

  String get generalSection => isEnglish ? 'General' : 'সাধারণ সেটিংস';
  String get themeLabel => isEnglish ? 'Theme' : 'থিম';
  String get themeLight => isEnglish ? 'Light' : 'সাদা';
  String get themeDark => isEnglish ? 'Dark' : 'কালো';
  String get themeOled => 'OLED';
  String get languageLabel => isEnglish ? 'Language' : 'ভাষা';
  String get numeralsLabel => isEnglish ? 'Numerals' : 'সংখ্যা';
  String get numeralsBn => 'বাংলা';
  String get vibrationTitle => isEnglish ? 'Vibration' : 'ভাইব্রেশন';
  String get vibrationSubtitle => isEnglish
      ? 'Vibrate when target completes (default)'
      : 'টার্গেট পূরণ হলে ভাইব্রেশন (ডিফল্ট)';
  String get perTapHapticTitle =>
      isEnglish ? 'Per-Tap Haptic' : 'প্রতি ট্যাপে হ্যাপটিক (Per-Tap)';
  String get perTapMutedNote => isEnglish
      ? 'Paused while main Vibration is OFF'
      : 'মূল ভাইব্রেশন বন্ধ থাকায় এখন নীরব আছে';
  String get perTapSubtitle => isEnglish
      ? 'Subtle haptic tick on every forward tap'
      : 'প্রতিবার ট্যাপ করলে হালকা ও সূক্ষ্ম ভাইব্রেশন';
  String get keepScreenOnTitle =>
      isEnglish ? 'Keep Screen On' : 'স্ক্রিন অন রাখুন';
  String get keepScreenOnSubtitle => isEnglish
      ? 'Prevent screen sleep while counting'
      : 'জিকিরের সময় স্ক্রিন অফ হবে না';
  String get volumeCountingTitle => isEnglish
      ? 'Volume Button Counting (Eyes-Free)'
      : 'ভলিউম বাটনে গণনা (Eyes-Free)';
  String get volumeCountingSubtitle => isEnglish
      ? 'Count with Volume Up without looking at the screen'
      : 'স্ক্রিনে না তাকিয়ে Volume Up চেপে জিকির গুনুন';
  String get volumeDownTitle =>
      isEnglish ? 'Also count with Volume Down' : 'Volume Down দিয়েও বাড়ান';
  String get volumeDownSubtitle => isEnglish
      ? 'Pressing Volume Down increments counter by +1'
      : 'Volume Down চাপলেও কাউন্টার ১ বাড়বে';

  String get alarmSection => isEnglish ? 'Zikr Alarm' : 'জিকির অ্যালার্ম';
  String get alarmRowTitle =>
      isEnglish ? 'Zikr Alarms & Schedule' : 'Zikr Alarm ও সময়সূচি';
  String alarmRowSubtitle(String enabled, String total) => isEnglish
      ? 'Active alarms: $enabled / $total · Morning, Evening, Night & Custom'
      : 'চালু অ্যালার্ম: $enabled / $total · সকাল, সন্ধ্যা, রাত ও কাস্টম';

  String get zikrListSection => isEnglish ? 'Zikr List' : 'জিকির লিস্ট';
  String get arrangeZikrTitle =>
      isEnglish ? 'Arrange Zikr List' : 'জিকির লিস্ট সাজান';
  String arrangeZikrSubtitle(String custom, String hidden) => isEnglish
      ? 'Custom Zikrs: $custom · Hidden: $hidden'
      : 'নিজের জিকির: $custom · সরানো: $hidden';
  String get addCustomZikrRow =>
      isEnglish ? '+ Add Custom Zikr' : '+ নিজের জিকির যোগ করুন';
  String get addCustomZikrSubtitle => isEnglish
      ? 'Add your own Zikr offline directly'
      : 'অফলাইনে সরাসরি নিজের জিকির যোগ করুন';
  String get combosRowTitle =>
      isEnglish ? 'Zikr Sets (Sequential)' : 'জিকির সেট (পরপর পড়া)';
  String combosRowSubtitle(String count) => isEnglish
      ? 'Total sets: $count · Create your own set'
      : 'মোট সেট: $count · নিজের সেট তৈরি করুন';

  String get resetAccountSection =>
      isEnglish ? 'Reset & Data' : 'রিসেট ও অ্যাকাউন্ট';
  String get resetCountsTitle =>
      isEnglish ? 'Clear All Counts' : 'সব কাউন্ট মুছে ফেলুন';
  String get resetCountsSubtitle => isEnglish
      ? 'All daily & weekly counts will reset to 0'
      : 'দিন ও সপ্তাহের কাউন্ট ০ হয়ে যাবে';
  String get resetCountsDialogTitle =>
      isEnglish ? 'Clear all counts?' : 'সব কাউন্ট মুছে ফেলবেন?';
  String get resetCountsDialogMsg => isEnglish
      ? 'All daily & weekly counts will reset to 0, keeping your Zikr list and custom entries.'
      : 'আপনার সব দিন ও সপ্তাহের কাউন্ট ০ হয়ে যাবে, তবে জিকির লিস্ট আর নিজের জিকির থেকে যাবে।';
  String get resetAllTitle =>
      isEnglish ? 'Reset All Data' : 'সব ডাটা রিসেট করুন';
  String get resetAllSubtitle => isEnglish
      ? 'Delete counts, custom Zikrs, sets & targets'
      : 'কাউন্ট, কাস্টম জিকির ও সেট মুছে যাবে';
  String get resetAllDialogTitle =>
      isEnglish ? 'Reset all data?' : 'সব ডাটা রিসেট করবেন?';
  String get resetAllDialogMsg => isEnglish
      ? 'All counts, custom Zikrs, and arranged lists will be permanently deleted.'
      : 'আপনার সব কাউন্ট, নিজের যোগ করা জিকির আর সাজানো লিস্ট একেবারে মুছে যাবে। পরে ফেরত পাবেন না।';
  String get confirmResetBtn => isEnglish ? 'Yes, Reset' : 'হ্যাঁ, রিসেট';
  String get aboutRowTitle =>
      isEnglish ? 'About App & Changelog' : 'অ্যাপ সম্পর্কে ও নতুন আপডেট';
  String get aboutRowSubtitle =>
      isEnglish ? 'Zikr · Version 1.9.1' : 'Zikr · ভার্সন ১.৯.১';

  // Reports & Heatmap & Exports
  String get reportsTitle =>
      isEnglish ? 'Analytics & Reports' : 'হিসাব ও রিপোর্ট';
  String get addPastDayBtn => isEnglish ? '+ Past Day' : '+ আগের দিন';
  String get csvExportBtn => isEnglish ? 'CSV Export' : 'CSV এক্সপোর্ট';
  String get summaryCardBtn => isEnglish ? 'Summary Card' : 'সামারি কার্ড';
  String get totalZikrKpi => isEnglish ? 'Total Zikr' : 'মোট জিকির';
  String get dailyAvgKpi => isEnglish ? 'Daily Average' : 'প্রতিদিনের গড়';
  String timesCount(String n) => isEnglish ? n : '$n বার';
  String perDayAvg(String v) => isEnglish ? '$v / day' : '$v / দিন';
  String streakDaysText(String n) =>
      isEnglish ? 'Streak: $n days' : 'টানা পড়েছেন: $n দিন';
  String bestDayText(String n) =>
      isEnglish ? 'Best day: $n' : 'সেরা দিন: $n';
  String activeDaysRatio(String active, String total) => isEnglish
      ? 'Active: $active/$total days'
      : 'সক্রিয়: $active/$total দিন';
  String get weekChartTitle =>
      isEnglish ? 'This Week' : 'সপ্তাহের হিসাব';
  String get lastWeekChartTitle =>
      isEnglish ? 'Last Week' : 'গত সপ্তাহের হিসাব';
  String get fourWeeksChartTitle =>
      isEnglish ? 'Last 4 Weeks' : 'গত ৪ সপ্তাহের হিসাব';
  String get fourWeeksBadge => isEnglish ? '4 weeks' : '৪ সপ্তাহ';
  String get thisWeekShort => isEnglish ? 'This wk' : 'এই সপ্তাহ';
  String get lastWeekShort => isEnglish ? 'Last wk' : 'গত সপ্তাহ';
  String get breakdownTitle =>
      isEnglish ? 'By Zikr Breakdown' : 'কোন জিকির কতবার';
  String get showOnlyRead => isEnglish ? 'Only counted' : 'শুধু পড়াগুলো';
  String get showAll => isEnglish ? 'Show all' : 'সব দেখান';
  String showAllWithCount(String n) =>
      isEnglish ? 'Show all ($n)' : 'সব দেখান ($n)';
  String get showLess => isEnglish ? 'Show less' : 'কম দেখান';
  String get emptyBreakdown => isEnglish
      ? 'No Zikr counted in this period yet.'
      : 'এই সময়ে এখনো কোনো জিকির গণনা করা হয়নি।';
  String get dailyHistoryTitle =>
      isEnglish ? 'Daily Log' : 'দৈনিক হিসাব';
  String get emptyDailyHistory => isEnglish
      ? 'No logged days in this period.'
      : 'এই সময়ে কোনো দিনের হিসাব নেই।';
  String dayEntrySummary(String entries, String total) => isEnglish
      ? '$entries Zikrs · $total total'
      : '$entriesটি জিকির · $total বার';
  String get editTooltip => isEnglish ? 'Edit' : 'এডিট';
  String get deleteDayTooltip =>
      isEnglish ? 'Delete day logs' : 'এই দিনের হিসাব মুছুন';
  String get deleteDayTitle =>
      isEnglish ? 'Delete logs for this day?' : 'এই দিনের হিসাব মুছবেন?';
  String deleteDayMsg(String dateText, String total) => isEnglish
      ? 'All $total counts on $dateText will be deleted.'
      : '$dateText তারিখের মোট $total বারের হিসাব মুছে যাবে।';
  String get confirmDeleteBtn => isEnglish ? 'Yes, Delete' : 'হ্যাঁ, মুছুন';
  String get yesBtn => isEnglish ? 'Yes' : 'হ্যাঁ';
  String get cancelDefaultBtn => isEnglish ? 'Cancel' : 'থাক, বাদ';
  String get cancelBtn => isEnglish ? 'Cancel' : 'বাতিল';
  String get saveBtn => isEnglish ? 'Save' : 'সেভ করুন';
  String get addBtn => isEnglish ? 'Add' : 'যোগ করুন';
  String get deleteBtn => isEnglish ? 'Delete' : 'মুছুন';

  // Monthly Heatmap
  String get monthlyHeatmapTitle => isEnglish
      ? 'Monthly Activity Calendar'
      : 'মাসিক ক্যালেন্ডার হিটম্যাপ';
  String get backToCurrentMonth =>
      isEnglish ? 'Back to current month' : 'এই মাসে ফিরে যান';
  String get prevMonthTooltip => isEnglish ? 'Previous month' : 'আগের মাস';
  String get nextMonthTooltip => isEnglish ? 'Next month' : 'পরের মাস';
  String get lessLabel => isEnglish ? 'Less' : 'কম';
  String get moreLabel => isEnglish ? 'More' : 'বেশি';
  String heatmapHighlight(String active, String best, {required bool hasBest}) =>
      hasBest
          ? (isEnglish ? 'Active $active d · Best $best' : 'সক্রিয় $active দিন · সেরা $best')
          : (isEnglish ? 'Active $active d' : 'সক্রিয় $active দিন');
  String selectedDayStats(String total, String count) => isEnglish
      ? 'Total: $total · $count Zikrs'
      : 'মোট: $total বার · $countটি জিকির';
  String get noLogsOnDate => isEnglish
      ? 'No Zikr logged on this date'
      : 'এই তারিখে কোনো জিকিরের হিসাব নেই';
  String get deleteSelectedDayTooltip =>
      isEnglish ? 'Delete selected day logs' : 'নির্বাচিত দিনের হিসাব মুছুন';
  String moreItemsChip(String n) => isEnglish ? '+$n more' : '+$nটি';

  // CSV Export & Summary Card
  String get csvExportTitle => isEnglish ? 'CSV Export' : 'CSV এক্সপোর্ট';
  String get noCsvData => isEnglish
      ? 'No logged entries in the selected range.'
      : 'নির্বাচিত সময়ে এক্সপোর্ট করার মতো কোনো হিসাব নেই।';
  String csvStatsLine(String days, String entries, String total) => isEnglish
      ? '$days days · $entries entries · Total $total'
      : '$days দিন · $entriesটি এন্ট্রি · মোট $total বার';
  String moreRowsLabel(String n) => isEnglish ? '... (+$n rows)' : '... (+$n সারি)';
  String get shareCsvBtn =>
      isEnglish ? 'Share CSV File' : 'CSV ফাইল শেয়ার করুন';
  String get saveFileBtn => isEnglish ? 'Save File' : 'ফাইল সেভ';
  String get copyCsvBtn => isEnglish ? 'Copy CSV' : 'CSV কপি';
  String get summaryCardTitle =>
      isEnglish ? 'Shareable Summary Card' : 'শেয়ারযোগ্য সামারি কার্ড';
  String get lightCardLabel => isEnglish ? 'Light Card' : 'হালকা কার্ড';
  String get darkCardLabel => isEnglish ? 'Dark Card' : 'গাঢ় কার্ড';
  String get shareCardImageBtn =>
      isEnglish ? 'Share Card as Image' : 'কার্ড ছবি হিসেবে শেয়ার করুন';
  String get saveImageBtn => isEnglish ? 'Save Image' : 'ছবি সেভ';
  String get shareTextBtn => isEnglish ? 'Share Text' : 'টেক্সট শেয়ার';
  String get cardBrandTag =>
      isEnglish ? 'Zikr · Summary' : 'জিকির · Zikr';
  String get cardAvgLabel => isEnglish ? 'Daily Avg' : 'দৈনিক গড়';
  String get cardStreakLabel => isEnglish ? 'Streak' : 'টানা স্ট্রিক';
  String get cardActiveDaysLabel => isEnglish ? 'Active Days' : 'সক্রিয় দিন';
  String get cardBestDayLabel => isEnglish ? 'Best Day' : 'সেরা দিন';
  String get cardMiniHeatmapLabel =>
      isEnglish ? 'Monthly Activity Heatmap' : 'মাসিক অ্যাক্টিভিটি হিটম্যাপ';
  String get cardTopZikrsLabel => isEnglish ? 'Top Zikrs' : 'শীর্ষ জিকির';
  String get cardDefaultFooter =>
      isEnglish ? 'Daily Zikr History' : 'দৈনিক জিকির হিস্ট্রি';
  String get alhamdulillahWord =>
      isEnglish ? 'Alhamdulillah' : 'আলহামদুলিল্লাহ';
  String daysUnit(String n) => isEnglish ? '$n d' : '$n দিন';
  String avgUnit(String v) => isEnglish ? '$v / d' : '$v বার';

  // Pickers, Sheets, Editors, Alarms & Auth
  String get selectZikrTitle =>
      isEnglish ? 'Choose Zikr' : 'জিকির বাছাই করুন';
  String get arrangeShortBtn => isEnglish ? 'Arrange' : 'সাজান';
  String get addShortBtn => isEnglish ? '+ New' : '+ নতুন';
  String get searchZikrHint =>
      isEnglish ? 'Search Zikr or meaning...' : 'জিকির বা অর্থ লিখুন...';
  String get allZikrsTab => isEnglish ? 'All Zikrs' : 'সব জিকির';
  String favouriteTab(String n) => 'Favourite ($n)';
  String get pinnedFavoritesHeader =>
      isEnglish ? 'Pinned Favourites' : 'পছন্দের জিকির (Pinned)';
  String get noPinnedFavoritesMsg => isEnglish
      ? 'No Favourite Zikr pinned yet.\nTap the star (★) button to pin.'
      : 'এখনো কোনো পছন্দের জিকির পিন করা হয়নি।\nতারকা (★) বাটনে ট্যাপ করে পিন করুন।';
  String get noMatchingFavorites =>
      isEnglish ? 'No matching Favourite Zikrs' : 'কোনো Favourite জিকির পাওয়া যায়নি';
  String get setsSectionHeader =>
      isEnglish ? 'Zikr Sets (Sequential)' : 'জিকির সেট (পরপর পড়া)';
  String get commonZikrsHeader =>
      isEnglish ? 'Common Zikrs' : 'সবার জন্য সাধারণ জিকির';
  String get noZikrFound =>
      isEnglish ? 'No Zikr found' : 'কোনো জিকির পাওয়া যায়নি';
  String setLabelBadge(String label, String total) =>
      isEnglish ? 'Set · $total' : 'সেট · $total';
  String get dragHintText => isEnglish
      ? 'Hold ⠿ to reorder, or hide items with −.'
      : '⠿ ধরে ওপরে-নিচে সাজান, আর − দিয়ে তালিকা থেকে সরান।';
  String get builtinLockedLabel => isEnglish
      ? 'Built-in · text locked'
      : 'আগের জিকির · লেখা লকড';
  String customTargetLabel(String t) =>
      isEnglish ? 'Custom · Target $t' : 'নিজের জিকির · টার্গেট $t';
  String hiddenZikrsTitle(String n) => isEnglish
      ? 'Hidden Zikrs ($n)'
      : 'তালিকা থেকে সরানো জিকির ($n)';

  String get customZikrEditTitle =>
      isEnglish ? 'Edit Custom Zikr' : 'কাস্টম জিকির এডিট করুন';
  String get customZikrNewTitle =>
      isEnglish ? 'New Custom Zikr' : 'নতুন কাস্টম জিকির';
  String get zikrNameRequired =>
      isEnglish ? 'Zikr Name *' : 'জিকিরের নাম *';
  String get zikrNameHint =>
      isEnglish ? 'e.g. SubhanAllah' : 'যেমন: সুবহানাল্লাহ';
  String get enterZikrNameError =>
      isEnglish ? 'Please enter a Zikr name' : 'জিকিরের নাম লিখুন';
  String get arabicOptional =>
      isEnglish ? 'Arabic (optional)' : 'আরবি (ঐচ্ছিক)';
  String get meaningOptional =>
      isEnglish ? 'Meaning (optional)' : 'অর্থ (ঐচ্ছিক)';
  String get meaningHint =>
      isEnglish ? 'Enter meaning' : 'বাংলা অর্থ লিখুন';
  String get virtueOptional =>
      isEnglish ? 'Virtue (optional)' : 'ফজিলত (ঐচ্ছিক)';
  String get virtueHint => isEnglish ? 'Enter virtue' : 'ফজিলত লিখুন';
  String get defaultTargetLabel =>
      isEnglish ? 'Default Target' : 'ডিফল্ট টার্গেট';

  String get comboNewTitle =>
      isEnglish ? 'New Zikr Set' : '+ নতুন সেট';
  String get comboEditTitle =>
      isEnglish ? 'Edit Zikr Set' : 'জিকির সেট এডিট করুন';
  String get comboCreateTitle =>
      isEnglish ? 'Create Zikr Set' : 'নতুন জিকির সেট তৈরি করুন';
  String get comboNameLabel => isEnglish ? 'Set Name' : 'সেটের নাম';
  String get comboNameHint =>
      isEnglish ? 'e.g. Morning Tasbih' : 'যেমন: সকালের তাসবিহ';
  String get comboStepsLabel =>
      isEnglish ? 'Steps (drag ⠿ to reorder)' : 'ধাপসমূহ (⠿ ধরে সাজান)';
  String get addNewStepLabel =>
      isEnglish ? 'Add Step' : 'নতুন ধাপ যোগ করুন';
  String get addStepBtn => isEnglish ? '+ Add Step' : '+ ধাপ যোগ';
  String stepIndexLabel(String idx) =>
      isEnglish ? 'Step $idx' : 'ধাপ $idx';
  String get todayTargetTitle =>
      isEnglish ? 'Session Target' : 'আজকের টার্গেট';
  String get customTargetField =>
      isEnglish ? 'Custom Target' : 'নিজের টার্গেট';
  String get bulkAddTitle => isEnglish ? 'Bulk Add' : 'একসাথে যোগ করুন';
  String get bulkAddPrompt =>
      isEnglish ? 'How many to add?' : 'কতবার যোগ করবেন?';
  String get pastDaySheetTitle =>
      isEnglish ? 'Add Past Day Log' : 'আগের দিনের হিসাব যোগ';
  String get dateLabel => isEnglish ? 'Date' : 'তারিখ';
  String get zikrFieldLabel => isEnglish ? 'Zikr' : 'জিকির';
  String get howManyRecited =>
      isEnglish ? 'How many times?' : 'কতবার পড়েছেন?';
  String get clearAllBtn => isEnglish ? 'Clear all' : 'সব মুছুন';
  String get clearAllDayTitle =>
      isEnglish ? 'Delete all logs for this day?' : 'এই দিনের সব হিসাব মুছবেন?';
  String get noLogsHere =>
      isEnglish ? 'No logs on this date.' : 'এই তারিখে কোনো হিসাব নেই।';
  String get addZikrToDateBtn =>
      isEnglish ? '+ Add Zikr to this date' : '+ এই দিনে জিকির যোগ করুন';
  String editEntryHint(String zero) => isEnglish
      ? 'Enter updated count (enter $zero to remove)'
      : 'সঠিক সংখ্যা লিখুন (মুছতে $zero দিন)';

  String comboDoneTitle(String name) =>
      isEnglish ? '$name Completed!' : '$name সম্পন্ন!';
  String get comboDoneMsg => isEnglish
      ? 'Would you like to recite another Zikr?'
      : 'এখন কি অন্য কোনো জিকির করবেন?';
  String get noRestartBtn => isEnglish ? 'No, Restart' : 'না, আবার শুরু';
  String get yesShowListBtn =>
      isEnglish ? 'Yes, Choose Zikr' : 'হ্যাঁ, তালিকা দেখুন';

  String get aboutTitle => isEnglish ? 'About Zikr' : 'Zikr সম্পর্কে';
  String get whatsNewTitle => isEnglish ? 'What\'s New' : 'নতুন কী এসেছে';
  String get newBadge => isEnglish ? 'New' : 'নতুন';

  // Alarms
  String get alarmsTitle => 'Zikr Alarm';
  String get newAlarmBtn => isEnglish ? '+ New Alarm' : '+ নতুন অ্যালার্ম';
  String get alarmSheetSubtitle => isEnglish
      ? 'Reminds you daily or on chosen days completely offline'
      : 'অফলাইনে প্রতিদিন বা নির্দিষ্ট দিনে জিকিরের সময় মনে করিয়ে দেবে';
  String get customAlarmTitle => 'Custom Zikr Alarm';
  String get customAlarmSubtitle => isEnglish
      ? 'Choose custom time, Zikr & repeat days'
      : 'নিজের পছন্দমতো সময়, জিকির ও দিন নির্বাচন করুন';
  String get alarmModeAlarm => isEnglish ? 'Alarm' : 'অ্যালার্ম';
  String get alarmModeReminder => isEnglish ? 'Reminder' : 'রিমাইন্ডার';
  String snoozeShort(String m) =>
      isEnglish ? 'Snooze: $m min' : 'স্নুজ: $m মিঃ';
  String get snoozeOff => isEnglish ? 'Snooze off' : 'স্নুজ বন্ধ';
  String get editAlarmTitle =>
      isEnglish ? 'Edit Alarm' : 'অ্যালার্ম এডিট করুন';
  String get newAlarmTitle =>
      isEnglish ? 'New Zikr Alarm' : 'নতুন জিকির অ্যালার্ম';
  String get alarmReliabilityTitle => isEnglish
      ? 'Reliability & Platform Notes'
      : 'অ্যালার্ম নির্ভরযোগ্যতা ও সীমাবদ্ধতা';
  String get alarmReliabilityBody => isEnglish
      ? '• Android: Allow Exact Alarms & Notifications and set Battery usage to Unrestricted for timely triggers.\n• iOS: Uses system Local Notifications; force-closing or Focus/DND modes may limit timing and sound.'
      : '• Android: Exact Alarm ও Notification অনুমতি চালু রাখুন এবং ফোনের Battery Optimization থেকে অ্যাপটিকে Unrestricted রাখলে ঠিক সময়ে অ্যালার্ম বাজবে।\n• iOS: সিস্টেমের Local Notification নিয়মে চলে; অ্যাপ ফোর্স-ক্লোজ করলে বা Focus/DND চালু থাকলে সময় ও সাউন্ড সীমিত হতে পারে।';

  // Auth
  String get authSubtitle => isEnglish
      ? 'Daily & Weekly Tasbih Counter'
      : 'দৈনিক ও সাপ্তাহিক তাসবিহ কাউন্টার';
  String get loginTab => isEnglish ? 'Sign In' : 'লগইন';
  String get signupTab => isEnglish ? 'Sign Up' : 'অ্যাকাউন্ট খুলুন';
  String get yourNameLabel => isEnglish ? 'Your Name' : 'আপনার নাম';
  String get emailLabel => isEnglish ? 'Email' : 'ইমেইল';
  String get yourEmailLabel => isEnglish ? 'Your Email' : 'আপনার ইমেইল';
  String get passwordLabel => isEnglish ? 'Password' : 'পাসওয়ার্ড';
  String get passwordHintNew =>
      isEnglish ? 'At least 8 characters' : 'কমপক্ষে ৮ অক্ষর';
  String get passwordHintExisting =>
      isEnglish ? 'Enter password' : 'পাসওয়ার্ড লিখুন';
  String get forgotPasswordBtn =>
      isEnglish ? 'Forgot password?' : 'পাসওয়ার্ড ভুলে গেছেন?';
  String get loginBtn => isEnglish ? 'Sign In' : 'লগইন করুন';
  String get createAccountBtn =>
      isEnglish ? 'Create Account' : 'অ্যাকাউন্ট খুলুন';
  String get sendResetBtn =>
      isEnglish ? 'Send Reset Link' : 'রিসেট লিংক পাঠান';
  String get backToLoginBtn =>
      isEnglish ? 'Back to Sign In' : 'লগইনে ফিরে যান';
  String get orLabel => isEnglish ? 'or' : 'অথবা';
  String get continueGuestBtn =>
      isEnglish ? 'Start Without Sign In' : 'লগইন ছাড়াই শুরু করুন';
  String get guestFooterNote => isEnglish
      ? 'Without signing in, data stays on this device only. Signing in later merges your counts into your local profile.'
      : 'লগইন ছাড়া হিসাব শুধু এই ডিভাইসে থাকবে। পরে লগইন বা অ্যাকাউন্ট খুললে সব হিসাব প্রোফাইলে চলে যাবে।';
}
