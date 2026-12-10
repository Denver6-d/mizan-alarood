/// The words of the interface. The app speaks Arabic only.
abstract final class Strings {
  static const String appName = 'ميزان العروض';
  static const String back = 'رجوع';

  // الميزان
  static const String analyzerTab = 'الميزان';
  static const String analyzerIntro =
      'اكتب البيت مشكولاً لتعرف بحره وتقطيعه وقافيته.';
  static const String sadr = 'الصدر';
  static const String ajuz = 'العجز';
  static const String sadrHint = 'اكتب الشطر الأول';
  static const String ajuzHint = 'اكتب الشطر الثاني';
  static const String analyze = 'زِنِ البيت';
  static const String trySample = 'جرّب بيتاً مشهوراً';
  static const String tashkeelToolbar = 'شريط التشكيل';

  // النتيجة
  static const String resultTitle = 'النتيجة';
  static const String analyzing = 'جارٍ وزن البيت…';
  static const String analysisFailed = 'تعذّر وزن البيت.';
  static const String nothingToScan = 'ليس في ما كتبتَ حروف عربية تُوزن.';
  static const String share = 'مشاركة النتيجة';
  static const String save = 'حفظ البيت';
  static const String unsave = 'إزالة البيت من المحفوظات';
  static const String soundVerse = 'بيت سليم الوزن';
  static const String brokenVerse = 'في البيت كسر';
  static const String meterPrefix = 'البحر';
  static const String nearestMeter = 'أقرب بحر';
  static const String arud = 'العروض';
  static const String darb = 'الضرب';
  static const String musarra = 'مصرّع';
  static const String alsoPossible = 'ويحتمل';
  static const String scansionOf = 'تقطيع';
  static const String tapFootHint = 'المس تفعيلة لترى كلماتها في البيت.';
  static const String arudiWriting = 'الكتابة العروضية والرموز';
  static const String brokenFoot = 'مكسورة';
  static const String wordLabel = 'كلمة';
  static const String expectedHere = 'ينتظر الوزن هنا';
  static const String foundHere = 'والذي في البيت';
  static const String breakHint = 'راجع حروف المدّ والتشكيل في هذه الكلمة.';
  static const String onlySadrBroken = 'العجز سليم، والكسر في الصدر.';
  static const String onlyAjuzBroken = 'الصدر سليم، والكسر في العجز.';
  static const String bothHalvesBroken = 'في الشطرين كسر.';
  static const String lineBroken = 'في الشطر كسر.';
  static const String noLetters = '—';
  static const String changeSeparator = '، ';
  static const String dot = ' · ';
  static const String notes = 'ملاحظات';

  // التشكيل الناقص
  static const String missingTitle = 'التشكيل ناقص';
  static const String missingExplanation =
      'لا يُوزن البيت بدقة قبل تشكيله، لأن الحركات هي التي تفرّق بين المتحرك '
      'والساكن. الكلمات المظلّلة تنقصها حركات.';
  static const String completeTashkeel = 'أكمل التشكيل';
  static const String whyTashkeel = 'لماذا يحتاج البيت إلى التشكيل؟';
  static const List<String> whyTashkeelAnswer = [
    'العروض يزن ما يُنطق لا ما يُكتب: كل حرف في البيت متحرك أو ساكن.',
    'والحركات هي التي تدلّ على ذلك؛ فكلمة «علم» تُقرأ عَلِمَ وعِلْمٌ وعَلَمٌ، '
        'ولكل قراءة وزن.',
    'فإذا نقص التشكيل تعدّدت القراءات، ولم يُعرف بحر البيت على وجه اليقين.',
  ];
  static const String missingBannerOne = 'كلمة ينقصها التشكيل';
  static const String missingBannerMany = 'كلمات ينقصها التشكيل';
  static const String missingBannerTail = 'قد لا تكون النتيجة دقيقة.';

  // القافية
  static const String qafiya = 'القافية';
  static const String rawi = 'الرويّ';
  static const String qafiyaType = 'النوع';
  static const String tasisAndDakhil = 'التأسيس والدخيل';
  static const String ridf = 'الردف';
  static const String wasl = 'الوصل';
  static const String khuruj = 'الخروج';
  static const String mutlaqa = 'مطلقة';
  static const String muqayyada = 'مقيدة';
  static const String maqsura = 'مقصورة';
  static const String or = 'أو';

  // آخر ما وزنت
  static const String history = 'آخر ما وزنت';
  static const String historyEmpty =
      'ستظهر هنا الأبيات التي تزنها، لتعود إليها بلمسة.';
  static const String delete = 'حذف';
  static const String cancel = 'إلغاء';
  static const String deleteEntryQuestion = 'أتحذف هذا البيت من السجل؟';

  // الإعدادات
  static const String settings = 'الإعدادات';
  static const String appearance = 'المظهر';
  static const String themeSystem = 'النظام';
  static const String themeLight = 'فاتح';
  static const String themeDark = 'داكن';
  static const String clearHistory = 'مسح السجل';
  static const String clearHistoryQuestion = 'أتمسح كل ما وزنته من أبيات؟';
  static const String clear = 'مسح';
  static const String historyCleared = 'مُسح السجل';
  static const String about = 'عن التطبيق';
  static const String version = 'الإصدار';
  static const String licenses = 'تراخيص الخطوط والمكتبات';
  static const String appVersion = '1.0.0';

  // البحور
  static const String metersTab = 'البحور';
  static const String metersIntro = 'البحور الستة عشر بتفعيلاتها وصورها.';
  static const String metersSearch = 'ابحث باسم البحر أو بتفعيلة';
  static const String clearSearch = 'مسح البحث';
  static const String mostUsedMeters = 'الأكثر استعمالاً';
  static const String otherMeters = 'بقية البحور';
  static const String noMeterFound = 'لا بحر بهذا الاسم ولا بهذه التفعيلة.';
  static const String mnemonicCaption = 'مفتاح البحر · صفي الدين الحلي';
  static const String meterForm = 'صورة البحر';
  static const String feetPerHalf = 'التفعيلات في كل شطر';
  static const String arudAndDarb = 'العروض والضرب';
  static const String hashwAllowed = 'ما يجوز في الحشو';
  static const String unchanged = 'سالم';
  static const String singleLine = 'شطر واحد: آخره عروضه وضربه';
  static const String unknownMeter = 'بحر غير معروف';
  static const List<String> arudOrdinals = [
    'العروض الأولى',
    'العروض الثانية',
    'العروض الثالثة',
    'العروض الرابعة',
  ];
  static const List<String> darbOrdinals = [
    'الضرب الأول',
    'الضرب الثاني',
    'الضرب الثالث',
    'الضرب الرابع',
    'الضرب الخامس',
  ];
}
