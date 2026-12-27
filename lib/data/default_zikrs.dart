import '../models/zikr_models.dart';

/// All 29 built-in Zikrs verbatim from kaziazim.com/zikr (v1.9.1).
const List<ZikrItem> kBuiltinZikrs = [
  ZikrItem(
    key: 'subhanallah',
    titleBn: 'সুবহানাল্লাহ',
    arabic: 'سُبْحَانَ اللَّهِ',
    meaningBn: 'আল্লাহ অতি পবিত্র।',
    virtueBn: 'তাসবিহে ফাতেমীর অংশ ও মীযানে ভারী আমল।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'alhamdulillah',
    titleBn: 'আলহামদুলিল্লাহ',
    arabic: 'الْحَمْدُ لِلَّهِ',
    meaningBn: 'সমস্ত প্রশংসা আল্লাহর জন্য।',
    virtueBn: 'মীযানের পাল্লা পূর্ণ করে দেয় (সহিহ মুসলিম)।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'allahu_akbar',
    titleBn: 'আল্লাহু আকবার',
    arabic: 'اللَّهُ أَكْبَرُ',
    meaningBn: 'আল্লাহ সর্বশ্রেষ্ঠ।',
    virtueBn: 'আসমান ও জমিনের মধ্যবর্তী স্থান পূর্ণ করে (সহিহ মুসলিম)।',
    defaultTarget: 34,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'astaghfirullah',
    titleBn: 'আস্তাগফিরুল্লাহ',
    arabic: 'أَسْتَغْفِرُ اللَّهَ',
    meaningBn: 'আমি আল্লাহর কাছে ক্ষমা প্রার্থনা করছি।',
    virtueBn: 'গুনাহ ক্ষমা, প্রশান্তি ও রিযিকের দুয়ার খোলে।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'la_ilaha_illallah',
    titleBn: 'লা ইলাহা ইল্লাল্লাহ',
    arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ',
    meaningBn: 'আল্লাহ ছাড়া কোনো সত্য উপাস্য নেই।',
    virtueBn: 'সর্বোত্তম জিকির (জামে তিরমিযি)।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'subhanallahi_wa_bihamdihi',
    titleBn: 'সুবহানাল্লাহি ওয়া বিহামদিহি',
    arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    meaningBn: 'আমি আল্লাহর প্রশংসাসহ পবিত্রতা ঘোষণা করছি।',
    virtueBn: 'দিনে ১০০ বার পড়লে সাগরের ফেনা সমান গুনাহ ক্ষমা হয় (বুখারি ও মুসলিম)।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'subhanallahi_wa_bihamdihi_azim',
    titleBn: 'সুবহানাল্লাহি ওয়া বিহামদিহি, সুবহানাল্লাহিল আযীম',
    arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ سُبْحَانَ اللَّهِ الْعَظِيمِ',
    meaningBn: 'আল্লাহর প্রশংসাসহ পবিত্রতা, মহান আল্লাহর পবিত্রতা।',
    virtueBn: 'জিহ্বায় হালকা, মীযানে ভারী ও রহমানের কাছে প্রিয় দুটি বাক্য (বুখারি ও মুসলিম)।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'la_hawla',
    titleBn: 'লা হাওলা ওয়া লা কুওয়াতা ইল্লা বিল্লাহ',
    arabic: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    meaningBn: 'আল্লাহ ছাড়া কোনো উপায় ও শক্তি নেই।',
    virtueBn: 'জান্নাতের অন্যতম গুপ্তধন (বুখারি ও মুসলিম)।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'allahumma_salli_ala_muhammad',
    titleBn: 'আল্লাহুম্মা সাল্লি আলা মুহাম্মাদ',
    arabic: 'اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ',
    meaningBn: 'হে আল্লাহ, মুহাম্মাদ (সা.)-এর ওপর রহমত বর্ষণ করুন।',
    virtueBn: '১ বার দরূদে ১০টি রহমত নাযিল ও ১০টি গুনাহ ক্ষমা হয় (সহিহ মুসলিম)।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'sallallahu_alaihi_wasallam',
    titleBn: 'সাল্লাল্লাহু আলাইহি ওয়াসাল্লাম',
    arabic: 'صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ',
    meaningBn: 'আল্লাহর রহমত ও শান্তি তাঁর ওপর বর্ষিত হোক।',
    virtueBn: 'নবীজি (সা.)-এর ওপর সংক্ষিপ্ত ও সহজ দরূদ।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'astaghfirullahal_azim_wa_atubu',
    titleBn: 'আস্তাগফিরুল্লাহাল আযীম ওয়া আতূবু ইলাইহি',
    arabic: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    meaningBn: 'আমি মহান আল্লাহর কাছে ক্ষমা চাই ও তাঁর কাছেই তওবা করি।',
    virtueBn: 'পূর্ণাঙ্গ সংক্ষিপ্ত ইস্তিগফার ও তওবার বাক্য।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'subhanallahil_azim',
    titleBn: 'সুবহানাল্লাহিল আযীম',
    arabic: 'سُبْحَانَ اللَّهِ الْعَظِيمِ',
    meaningBn: 'মহান আল্লাহ অতি পবিত্র।',
    virtueBn: 'সহজ ও অত্যন্ত ফজিলতপূর্ণ তাসবিহ।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'allahumma_salli_wa_sallim_nabiyyina',
    titleBn: 'আল্লাহুম্মা সাল্লি ওয়া সাল্লিম আলা নাবিয়্যিনা মুহাম্মদ',
    arabic: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ',
    meaningBn: 'হে আল্লাহ, আমাদের নবী মুহাম্মাদ (সা.)-এর ওপর রহমত ও শান্তি বর্ষণ করুন।',
    virtueBn: 'নবীজি (সা.)-এর ওপর পূর্ণাঙ্গ সংক্ষিপ্ত দরূদ ও সালাম।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'la_ilaha_wahdahu',
    titleBn: 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু লা শারীকা লাহু...',
    arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
    meaningBn: 'এক আল্লাহ ছাড়া কোনো উপাস্য নেই, তাঁর শরীক নেই; রাজত্ব ও প্রশংসা তাঁরই, তিনি সবকিছুর ওপর ক্ষমতাবান।',
    virtueBn: 'দিনে ১০০ বার পড়লে ১০টি গোলাম আজাদের সমান সওয়াব (বুখারি ও মুসলিম)।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'four_beloved_words',
    titleBn: 'সুবহানাল্লাহি ওয়ালহামদু লিল্লাহি ওয়া লা ইলাহা ইল্লাল্লাহু ওয়াল্লাহু আকবার',
    arabic: 'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَٰهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ',
    meaningBn: 'আল্লাহ পবিত্র, সব প্রশংসা তাঁরই, তিনি ছাড়া উপাস্য নেই, আল্লাহ সর্বশ্রেষ্ঠ।',
    virtueBn: 'আল্লাহর কাছে সবচেয়ে প্রিয় চারটি বাক্য (সহিহ মুসলিম)।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'la_hawla_aliyyil_azim',
    titleBn: 'লা হাওলা ওয়ালা কুওয়াতা ইল্লা বিল্লাহিল আলিয়্যিল আজিম',
    arabic: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ',
    meaningBn: 'মহান ও সর্বোচ্চ আল্লাহ ছাড়া কোনো উপায় ও শক্তি নেই।',
    virtueBn: 'শক্তি, সাহায্য ও অন্তরের প্রশান্তির পূর্ণাঙ্গ জিকির।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'kalimah_tayyibah',
    titleBn: 'লা ইলাহা ইল্লাল্লাহু মুহাম্মাদুর রাসুলুল্লাহ',
    arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ مُحَمَّدٌ رَسُولُ اللَّهِ',
    meaningBn: 'আল্লাহ ছাড়া কোনো উপাস্য নেই, মুহাম্মাদ (সা.) আল্লাহর রাসূল।',
    virtueBn: 'কালিমা তাইয়্যিবা — ঈমানের মূল ঘোষণা।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'hasbunallah',
    titleBn: 'হাসবুনাল্লাহু ওয়া নি\'মাল ওয়াকীল',
    arabic: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
    meaningBn: 'আল্লাহই আমাদের জন্য যথেষ্ট, তিনি কতই না উত্তম কর্মবিধায়ক।',
    virtueBn: 'আল্লাহর ওপর পূর্ণ ভরসা রাখার দোয়া (সূরা আলে ইমরান ৩:১৭৩)।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'dua_yunus',
    titleBn: 'লা ইলাহা ইল্লা আনতা সুবহানাকা ইন্নি কুনতু মিনায যালিমীন',
    arabic: 'لَا إِلَٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
    meaningBn: 'আপনি ছাড়া কোনো উপাস্য নেই, আপনি পবিত্র; নিশ্চয়ই আমি যালিমদের অন্তর্ভুক্ত।',
    virtueBn: 'দুশ্চিন্তা ও বিপদমুক্তির দোয়া (সূরা আম্বিয়া ২১:৮৭)।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'astaghfirullah_ghafur_rahim',
    titleBn: 'আস্তাগফিরুল্লাহ ইন্নাল্লাহা গাফুরুর রাহিম',
    arabic: 'أَسْتَغْفِرُ اللَّهَ إِنَّ اللَّهَ غَفُورٌ رَحِيمٌ',
    meaningBn: 'আমি আল্লাহর কাছে ক্ষমা চাই, নিশ্চয়ই আল্লাহ অতি ক্ষমাশীল, পরম দয়ালু।',
    virtueBn: 'ক্ষমা ও তাওবার সংক্ষিপ্ত ও হৃদয়গ্রাহী জিকির।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'allahummaghfirli',
    titleBn: 'আল্লাহুম্মাগফিরলী',
    arabic: 'اللَّهُمَّ اغْفِرْ لِي',
    meaningBn: 'হে আল্লাহ, আমাকে ক্ষমা করুন।',
    virtueBn: 'সহজ ও সংক্ষিপ্ত ক্ষমা প্রার্থনার দোয়া।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'rabbighfirli_warhamni',
    titleBn: 'রব্বিগফিরলী ওয়ারহামনী',
    arabic: 'رَبِّ اغْفِرْ لِي وَارْحَمْنِي',
    meaningBn: 'হে আমার রব, আমাকে ক্ষমা করুন ও দয়া করুন।',
    virtueBn: 'ক্ষমা ও আল্লাহর রহমত কামনার দোয়া।',
    defaultTarget: 100,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'alhamdulillah_ala_kulli_hal',
    titleBn: 'আলহামদুলিল্লাহি আলা কুল্লি হাল',
    arabic: 'الْحَمْدُ لِلَّهِ عَلَىٰ كُلِّ حَالٍ',
    meaningBn: 'সকল অবস্থাতেই সমস্ত প্রশংসা আল্লাহর জন্য।',
    virtueBn: 'সুখ-দুঃখ সব পরিস্থিতিতে শুকরিয়া আদায়ের বাক্য।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'allahumma_ajirni',
    titleBn: 'আল্লাহুম্মা আজিরনী মিনান নার',
    arabic: 'اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ',
    meaningBn: 'হে আল্লাহ, আমাকে জাহান্নামের আগুন থেকে রক্ষা করুন।',
    virtueBn: 'ফজর ও মাগরিবের পর ৭ বার পড়া সুন্নাত (আবু দাউদ)।',
    defaultTarget: 7,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'ya_muqallibal_qulub',
    titleBn: 'ইয়া মুকাল্লিবাল কুলূব, সাব্বিত ক্বালবী আলা দীনিক',
    arabic: 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَىٰ دِينِكَ',
    meaningBn: 'হে অন্তরসমূহের পরিবর্তনকারী, আমার অন্তরকে আপনার দীনের ওপর অবিচল রাখুন।',
    virtueBn: 'নবীজি (সা.)-এর অধিক পঠিত দোয়া (তিরমিযি)।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'ya_hayyu_ya_qayyum',
    titleBn: 'ইয়া হাইয়্যু ইয়া ক্বাইয়ূমু বিরাহমাতিকা আস্তাগীস',
    arabic: 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ',
    meaningBn: 'হে চিরঞ্জীব, হে চিরস্থায়ী, আপনার রহমতের অসীলায় সাহায্য চাই।',
    virtueBn: 'সংকট ও কষ্টে আল্লাহর সাহায্য চাওয়ার দোয়া।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'ya_zal_jalali',
    titleBn: 'ইয়া জালজালালি ওয়াল ইকরাম',
    arabic: 'يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
    meaningBn: 'হে মহিমাময় ও সম্মানিত সত্তা।',
    virtueBn: 'এ নামে নিয়মিত দোয়া করতে উৎসাহিত করা হয়েছে (তিরমিযি)।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'rabbi_inni_lima_anzalta',
    titleBn: 'রব্বি ইন্নি লিমা আনযালতা ইলাইয়া মিন খাইরিন ফাকীর',
    arabic: 'رَبِّ إِنِّي لِمَا أَنْزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ',
    meaningBn: 'হে রব, আপনি আমার প্রতি যে কল্যাণই নাযিল করবেন, আমি তার মুখাপেক্ষী।',
    virtueBn: 'কল্যাণ ও উত্তম রিযিকের দোয়া (সূরা কাসাস ২৮:২৪)।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
  ZikrItem(
    key: 'ya_hannan_ya_mannan',
    titleBn: 'ইয়া হান্নান, ইয়া মান্নান',
    arabic: 'يَا حَنَّانُ يَا مَنَّانُ',
    meaningBn: 'হে পরম করুণাময়, হে পরম দাতা।',
    virtueBn: 'আল্লাহর রহমত ও অনুগ্রহ কামনার সংক্ষিপ্ত ডাক।',
    defaultTarget: 33,
    isBuiltin: true,
  ),
];

/// Built-in default Zikr Set (তাসবিহে ফাতেমী).
const ZikrCombo kDefaultFatemiCombo = ZikrCombo(
  key: 'fatemi',
  titleBn: 'তাসবিহে ফাতেমী',
  isBuiltin: true,
  steps: [
    ZikrComboStep(zikrKey: 'subhanallah', target: 33),
    ZikrComboStep(zikrKey: 'alhamdulillah', target: 33),
    ZikrComboStep(zikrKey: 'allahu_akbar', target: 34),
  ],
);

/// Built-in default Zikr Alarms (morning, evening, night).
const List<ZikrAlarm> kDefaultZikrAlarms = [
  ZikrAlarm(
    id: 'preset_morning',
    titleBn: 'সকালের জিকির',
    hour: 6,
    minute: 0,
    enabled: false,
    targetType: 'zikr',
    targetKey: 'subhanallahi_wa_bihamdihi',
    repeatDays: kWeekdaysSatToFri,
    mode: ZikrAlarmMode.alarm,
    snoozeMinutes: 5,
    isPreset: true,
  ),
  ZikrAlarm(
    id: 'preset_evening',
    titleBn: 'সন্ধ্যার জিকির',
    hour: 17,
    minute: 30,
    enabled: false,
    targetType: 'zikr',
    targetKey: 'astaghfirullah',
    repeatDays: kWeekdaysSatToFri,
    mode: ZikrAlarmMode.alarm,
    snoozeMinutes: 5,
    isPreset: true,
  ),
  ZikrAlarm(
    id: 'preset_night',
    titleBn: 'রাতের জিকির',
    hour: 21,
    minute: 0,
    enabled: false,
    targetType: 'combo',
    targetKey: 'fatemi',
    repeatDays: kWeekdaysSatToFri,
    mode: ZikrAlarmMode.reminder,
    snoozeMinutes: 10,
    isPreset: true,
  ),
];

const String kAppVersionBn = 'ভার্সন ১.৯.১';
const String kAboutDescriptionBn =
    'এটি একটি অলাভজনক (Non-profit) ও ব্যক্তিগত উদ্যোগ। কোনো বিজ্ঞাপন বা লাভের জন্য নয় — প্রতিদিন ও প্রতি সপ্তাহের জিকিরের হিসাব যেন সহজে ও অফলাইনে রাখা যায়, সেই আগ্রহ থেকেই বানানো।';

const List<ChangelogRelease> kChangelogReleases = [
  ChangelogRelease(
    version: 'ভার্সন ১.৯.১',
    isNew: true,
    items: [
      'আরও দ্রুত ও হালকা সিঙ্ক: কাউন্ট এখন ৩০ সেকেন্ড বিরতি, অ্যাপ মিনিমাইজ বা বন্ধের সময় একসাথে সেভ হয় — সার্ভার লোড ও ডাটা খরচ অনেক কমেছে।',
      'প্রতি সিঙ্কে পুরো হিসাব না পাঠিয়ে শুধু পরিবর্তনটুকুই আদান-প্রদান হয় (ডাটা আগের মতোই ফোনে নিরাপদ থাকে)।',
      'অযথা সেশন আপডেট ও বারবার ডাটা টানা বন্ধ করে অ্যাপের গতি ও স্থায়িত্ব বাড়ানো হয়েছে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.৯',
    items: [
      'ডিফল্ট জিকির সেট ফিক্স: “তাসবিহে ফাতেমী” এখন ডাটাবেস থেকেই সব নতুন ও পুরোনো ইউজারের জন্য দেখানো হচ্ছে।',
      'নিজের জিকির সেট সেভ না হওয়া ও ফোনের পুরোনো ক্যাশ আটকে থাকার সমস্যা পুরোপুরি ঠিক করা হয়েছে।',
      'অফলাইন স্টোরেজ আরও নির্ভরযোগ্য করা হয়েছে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.৮',
    items: [
      'জিকির সেট: তাসবিহে ফাতেমী (৩৩+৩৩+৩৪) সহ নিজের সেট তৈরি করুন — টার্গেট পূর্ণ হলেই নিজে পরের জিকিরে চলে যাবে।',
      'তাসবিহ স্ট্র্যান্ড একটু বামে আনা হয়েছে এবং দুই পাশে প্রশস্ত টাচ/ট্যাপ এরিয়া যোগ করা হয়েছে।',
      'মোবাইলেও ⠿ ধরে ড্র্যাগ করে জিকির লিস্ট ও সেটের ধাপ সাজানো যাবে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.৭',
    items: [
      'দানার বর্ডার সমস্যা পুরোপুরি ঠিক করা হয়েছে এবং ছোট-বড় সব স্ক্রিনে কাউন্টার মাঝখানে রাখা হয়েছে।',
      'ফোকাস মোডের উপরে জিকিরের বাংলা নাম দেখানো হচ্ছে।',
      'কাউন্টারের পছন্দ (তাসবিহ/সার্কেল) সংরক্ষিত থাকে এবং সপ্তাহ শনিবার থেকে শুরু হয়।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.৬',
    items: [
      'নতুন বর্ডার-মুক্ত পরিষ্কার ডিজাইন ও আরও মসৃণ গোল তাসবিহ দানা।',
      'সেট করা টার্গেট অনুযায়ী (৭, ৩৩, ১০০ বা যেকোনো সংখ্যা) আলাদা মার্কার দানা।',
      'শুধু টার্গেট পূরণ হলে ১টি মাঝারি ভাইব্রেশন — সাউন্ড ও প্রতি দানার ভাইব্রেশন বাদ দেওয়া হয়েছে।',
      'জিকিরের নাম পুরো জায়গায় দেখাবে; নিচের তীর বাটনে আরবি দেখা যাবে এবং গণনা শুরু করলে নিজেই লুকাবে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.৫',
    items: [
      'ফোকাস মোডের বাটন নিচের মেনুতে দেওয়া হয়েছে, আর সেটিংস খোলা যাবে ওপরের প্রোফাইল আইকন থেকে।',
      'সেটিংস পেজ আরও সহজ ও পরিষ্কার করা হয়েছে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.৪',
    items: [
      'ফোকাস মোড: শুধু বড় কাউন্টার আর সংখ্যা — একদম শান্ত পরিবেশ।',
      'তাসবিহ দানা স্লাইড: আসল তাসবিহের মতো একটা একটা দানা সরিয়ে গণনা করার সুবিধা (সেটিংস থেকে বেছে নেওয়া যাবে)।',
      'অ্যাপের বাংলা লেখাগুলো আরও সহজ ও স্বাভাবিক করা হয়েছে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.৩',
    items: [
      'কাউন্টার স্ক্রিন আরও পরিষ্কার করা হয়েছে।',
      'অ্যাপ সম্পর্কে ও আপডেট লিস্ট (About) যুক্ত হয়েছে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.২',
    items: [
      'সব জিকির ও হিসাব নিরাপদ আইডি দিয়ে যুক্ত করা হয়েছে।',
      'হোম স্ক্রিনের জন্য পরিষ্কার আইকন ও ইন-অ্যাপ কনফার্ম বক্স যোগ হয়েছে।',
    ],
  ),
  ChangelogRelease(
    version: 'ভার্সন ১.০ – ১.১',
    items: [
      'বেশি পড়া ২৯টি ছোট জিকির, নিজের জিকির যোগ/এডিট ও লিস্ট সাজানোর সুবিধা।',
      'অফলাইনে গণনা, দৈনিক ও সাপ্তাহিক রিপোর্ট।',
      'লগইন ছাড়া গেস্ট মোড ও লগইন/সাইনআপে হিসাব যুক্ত হওয়ার সুবিধা।',
    ],
  ),
];

/// English transliteration, meaning, and virtue for all 29 built-in Zikrs.
const Map<String, ({String title, String meaning, String virtue})>
    kBuiltinZikrEn = {
  'subhanallah': (
    title: 'SubhanAllah',
    meaning: 'Glory be to Allah (He is free from every imperfection).',
    virtue: 'Part of Tasbih Fatimi and heavy on the Scale of deeds.',
  ),
  'alhamdulillah': (
    title: 'Alhamdulillah',
    meaning: 'All praise and thanks belong to Allah.',
    virtue: 'Fills the Scale of deeds (Sahih Muslim).',
  ),
  'allahu_akbar': (
    title: 'Allahu Akbar',
    meaning: 'Allah is the Greatest.',
    virtue: 'Fills what is between the heavens and the earth (Sahih Muslim).',
  ),
  'astaghfirullah': (
    title: 'Astaghfirullah',
    meaning: 'I seek forgiveness from Allah.',
    virtue: 'Opens doors to forgiveness, inner peace, and provision.',
  ),
  'la_ilaha_illallah': (
    title: 'La ilaha illAllah',
    meaning: 'There is no deity worthy of worship except Allah.',
    virtue: 'The best of remembrance (Jami at-Tirmidhi).',
  ),
  'subhanallahi_wa_bihamdihi': (
    title: 'SubhanAllahi wa bihamdihi',
    meaning: 'Glory and praise be to Allah.',
    virtue:
        'Whoever says it 100 times a day has their sins forgiven even if like sea foam (Bukhari & Muslim).',
  ),
  'subhanallahi_wa_bihamdihi_azim': (
    title: 'SubhanAllahi wa bihamdihi, SubhanAllahil Azim',
    meaning: 'Glory and praise be to Allah; glory be to Allah the Supreme.',
    virtue:
        'Two phrases light on the tongue, heavy on the Scale, and beloved to the Most Merciful (Bukhari & Muslim).',
  ),
  'la_hawla': (
    title: 'La hawla wa la quwwata illa billah',
    meaning: 'There is no power and no strength except through Allah.',
    virtue: 'A treasure from the treasures of Paradise (Bukhari & Muslim).',
  ),
  'allahumma_salli_ala_muhammad': (
    title: 'Allahumma salli ala Muhammad',
    meaning: 'O Allah, send blessings upon Muhammad (peace be upon him).',
    virtue:
        'One blessing earns 10 mercies from Allah and erases 10 sins (Sahih Muslim).',
  ),
  'sallallahu_alaihi_wasallam': (
    title: 'Sallallahu alayhi wa sallam',
    meaning: 'May Allah send peace and blessings upon him.',
    virtue: 'A brief and easy salawat upon the Prophet (peace be upon him).',
  ),
  'astaghfirullahal_azim_wa_atubu': (
    title: 'Astaghfirullahal Azim wa atubu ilayhi',
    meaning: 'I seek forgiveness from Allah the Almighty and turn to Him in repentance.',
    virtue: 'A complete concise expression of forgiveness and repentance.',
  ),
  'subhanallahil_azim': (
    title: 'SubhanAllahil Azim',
    meaning: 'Glory be to Allah, the Supreme.',
    virtue: 'An easy tasbih of great reward.',
  ),
  'allahumma_salli_wa_sallim_nabiyyina': (
    title: 'Allahumma salli wa sallim ala Nabiyyina Muhammad',
    meaning: 'O Allah, send blessings and peace upon our Prophet Muhammad.',
    virtue: 'A complete concise prayer of blessings and peace.',
  ),
  'la_ilaha_wahdahu': (
    title: 'La ilaha illAllahu wahdahu la sharika lahu...',
    meaning:
        'None has the right to be worshipped but Allah alone without partner; to Him belong sovereignty and praise, and He is over all things omnipotent.',
    virtue:
        'Saying it 100 times a day equals freeing 10 slaves in reward (Bukhari & Muslim).',
  ),
  'four_beloved_words': (
    title: 'SubhanAllahi walhamdulillahi wa la ilaha illAllahu wallahu Akbar',
    meaning:
        'Glory be to Allah, all praise be to Allah, none has the right to be worshipped but Allah, and Allah is the Greatest.',
    virtue: 'The four most beloved words to Allah (Sahih Muslim).',
  ),
  'la_hawla_aliyyil_azim': (
    title: 'La hawla wa la quwwata illa billahil Aliyyil Azim',
    meaning:
        'There is no might and no power except by Allah, the Most High, the Most Great.',
    virtue: 'Full remembrance seeking strength, help, and serenity.',
  ),
  'kalimah_tayyibah': (
    title: 'La ilaha illAllahu Muhammadur Rasulullah',
    meaning: 'There is no god but Allah, Muhammad is the Messenger of Allah.',
    virtue: 'Kalimah Tayyibah — the foundational testimony of faith.',
  ),
  'hasbunallah': (
    title: 'HasbunAllahu wa ni\'mal Wakil',
    meaning: 'Sufficient for us is Allah, and He is the best Disposer of affairs.',
    virtue: 'A supplication of complete reliance on Allah (Al-Imran 3:173).',
  ),
  'dua_yunus': (
    title: 'La ilaha illa Anta Subhanaka inni kuntu minaz-zalimin',
    meaning:
        'There is no deity except You; exalted are You. Indeed, I have been of the wrongdoers.',
    virtue: 'Supplication for relief from distress and hardship (Al-Anbiya 21:87).',
  ),
  'astaghfirullah_ghafur_rahim': (
    title: 'Astaghfirullah innAllaha Ghafurur Rahim',
    meaning:
        'I seek forgiveness from Allah; surely Allah is Oft-Forgiving, Most Merciful.',
    virtue: 'Heartfelt remembrance of repentance and mercy.',
  ),
  'allahummaghfirli': (
    title: 'Allahummaghfir li',
    meaning: 'O Allah, forgive me.',
    virtue: 'A short, direct supplication for forgiveness.',
  ),
  'rabbighfirli_warhamni': (
    title: 'Rabbighfir li warhamni',
    meaning: 'My Lord, forgive me and have mercy upon me.',
    virtue: 'Seeking both forgiveness and Allah\'s mercy.',
  ),
  'alhamdulillah_ala_kulli_hal': (
    title: 'Alhamdulillahi ala kulli hal',
    meaning: 'All praise is due to Allah in every condition.',
    virtue: 'Expressing gratitude in both ease and hardship.',
  ),
  'allahumma_ajirni': (
    title: 'Allahumma ajirni minan-nar',
    meaning: 'O Allah, protect me from the Hellfire.',
    virtue: 'Sunnah to recite 7 times after Fajr and Maghrib (Abu Dawud).',
  ),
  'ya_muqallibal_qulub': (
    title: 'Ya Muqallibal qulub, thabbit qalbi ala dinik',
    meaning: 'O Turner of hearts, keep my heart firm upon Your religion.',
    virtue: 'Frequent supplication of the Prophet (Jami at-Tirmidhi).',
  ),
  'ya_hayyu_ya_qayyum': (
    title: 'Ya Hayyu Ya Qayyum bi-rahmatika astaghith',
    meaning: 'O Ever-Living, O Sustainer, in Your mercy I seek relief.',
    virtue: 'Seeking Allah\'s help during hardship and distress.',
  ),
  'ya_zal_jalali': (
    title: 'Ya Dhal-Jalali wal-Ikram',
    meaning: 'O Possessor of Majesty and Honor.',
    virtue: 'Encouraged to invoke consistently in supplication (at-Tirmidhi).',
  ),
  'rabbi_inni_lima_anzalta': (
    title: 'Rabbi inni lima anzalta ilayya min khayrin faqir',
    meaning:
        'My Lord, indeed I am, for whatever good You would send down to me, in need.',
    virtue: 'Supplication for goodness and lawful provision (Al-Qasas 28:24).',
  ),
  'ya_hannan_ya_mannan': (
    title: 'Ya Hannan, Ya Mannan',
    meaning: 'O Most Compassionate, O Bestower of Favors.',
    virtue: 'Calling upon Allah for mercy and grace.',
  ),
};

const String kFatemiComboTitleEn = 'Tasbih Fatimi';

const Map<String, String> kPresetAlarmTitleEn = {
  'preset_morning': 'Morning Zikr',
  'preset_evening': 'Evening Zikr',
  'preset_night': 'Night Zikr',
};

const String kAppVersionEn = 'Version 1.9.1';
const String kAboutDescriptionEn =
    'A non-profit, personal offline-first project built without ads or monetization so anyone can track daily, weekly, and monthly Zikr effortlessly.';

const List<ChangelogRelease> kChangelogReleasesEn = [
  ChangelogRelease(
    version: 'Version 1.9.1',
    isNew: true,
    items: [
      'Faster, lighter offline storage and instant counting without sluggish sync.',
      'Monthly Heatmap, CSV Export, Summary Cards, Pure Black OLED theme, Per-Tap Haptics, Home Widget, and Full English UI support.',
      'Clean local backup across Hive boxes for reliability.',
    ],
  ),
  ChangelogRelease(
    version: 'Version 1.8',
    items: [
      'Zikr Sets (Combos): recite sequential sets like Tasbih Fatimi (33+33+34) with automatic step advancement.',
      'Interactive 3D matte Tasbih strand and Tap Circle modes with Focus screen.',
      'Reorder your Zikr list and combo steps by dragging.',
    ],
  ),
];
