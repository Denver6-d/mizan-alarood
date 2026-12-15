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
  static const String sadrMissing = 'اكتب الصدر ليكتمل البيت';
  static const String ajuzMissing = 'اكتب العجز ليكتمل البيت';
  static const String verseMode = 'بيت كامل';
  static const String halfMode = 'شطر واحد';
  static const String half = 'الشطر';
  static const String halfHint =
      'لتجربة شطر أثناء النظم، أو لأبيات المشطور والمنهوك.';
  static const String analyzeHalf = 'زِنِ الشطر';
  static const String halfMissing = 'اكتب الشطر ليُوزن';
  static const String trySample = 'جرّب بيتاً مشهوراً';
  static const String tashkeelToolbar = 'شريط التشكيل';

  // النتيجة
  static const String resultTitle = 'النتيجة';
  static const String analyzing = 'جارٍ وزن البيت…';
  static const String analysisFailed = 'تعذّر وزن البيت.';
  static const String nothingToScan = 'ليس في ما كتبتَ حروف عربية تُوزن.';
  static const String share = 'مشاركة النتيجة';
  static const String soundVerse = 'بيت سليم الوزن';
  static const String brokenVerse = 'في البيت كسر';
  static const String soundHalf = 'شطر سليم الوزن';
  static const String brokenHalf = 'في الشطر كسر';
  static const String meterPrefix = 'البحر';
  static const String halfOfMeter = 'شطر من البحر';
  static const String sadrOfMeter = 'صدر من البحر';
  static const String ajuzOfMeter = 'عجز من البحر';
  static const String lastFoot = 'آخره';
  static const String alsoHalfOf = 'ويصلح شطراً من';

  /// Before the meters a broken half is as near to as the one named.
  static const String mayAlsoBe = 'وقد يكون من';

  /// After the meters named, when more are as near.
  static const String andOthers = 'وغيرها';
  static const String halfHeadline = 'شطر';
  static const String nearestMeter = 'قريب من البحر';

  // الأحكام الأربعة
  static const String markError = 'الوزن مختلّ في التشكيل';
  static const String repairLead = 'يستقيم الوزن إذا عدّلت حركات';
  static const String repairMarks = 'صحّح التشكيل تلقائياً';
  static const String marksRepaired = 'صحّحنا التشكيل';
  static const String scansAs = 'يستقيم على البحر';
  static const String repairedLead = 'عدّلنا حركات';
  static const String ifMarksRight = 'أو، إن كان تشكيلك صحيحاً:';
  static const String adoptRepair = 'اعتمد التصحيح';
  static const String undoRepair = 'تراجع';
  static const String unmetered = 'البيت غير موزون';
  static const String unmeteredHalf = 'الشطر غير موزون';
  static const String unmeteredBody = 'لا يقترب من أي بحر من البحور الستة عشر.';
  static const String learnMeters = 'تعرّف على البحور';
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

  // اقتراح تشكيل
  static const String suggesting = 'نقترح تشكيلاً…';
  static const String suggestionTitle = 'اقتراح تشكيل';
  static const String suggestionCertain = 'اقترحنا تشكيلاً يستقيم به الوزن';
  static const String suggestionLikely = 'الوزن مرجَّح لا مؤكَّد';
  static const String mostLikely = 'الأرجح';
  static const String suggestionCaption =
      'راجع التشكيل المقترح، فقد تخطئ بعض الحركات.';
  static const String suggestionCaptionWider =
      'وجدنا الوزن بعد بحث أوسع، والتشكيل المقترح أقل دقة، فراجعه كلمةً كلمة.';
  static const String adoptSuggestion = 'اعتمد هذا التشكيل';
  static const String markMyself = 'سأشكّل بنفسي';
  static const String noMeterWithoutTashkeel =
      'لم نجد وزناً يستقيم به البيت دون تشكيل.';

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
  static const String themeSystem = 'حسب الهاتف';
  static const String themeLight = 'فاتح';
  static const String themeDark = 'داكن';
  static const String historySection = 'السجل';
  static const String clearHistory = 'مسح سجل الأبيات';
  static const String clearHistoryQuestion = 'أتمسح كل ما وزنته من أبيات؟';
  static const String clear = 'مسح';
  static const String historyCleared = 'مُسح السجل';
  static const String about = 'حول التطبيق';
  static const String version = 'الإصدار';
  static const String fontLicenses = 'رخص الخطوط';
  static const String privacyPolicy = 'سياسة الخصوصية';

  /// Kept in Western digits, as the stores and the pubspec write it.
  static const String appVersion = '1.0.0';
  static const String copyright = 'ميزان العروض · © ٢٠٢٦ Denver';
  static const String offlineNote =
      'يعمل على هاتفك دون حساب، ولا يتصل بالإنترنت إلا لتنزيل دواوين المكتبة.';
  static const List<String> privacyParagraphs = [
    'لا يجمع ميزان العروض أيّ بيانات عنك، ولا يرسل شيئاً ممّا تكتبه إلى أيّ '
        'جهة.',
    'لا يحتاج إلى حساب ولا إلى تسجيل.',
    'يعمل على هاتفك: الأبيات التي تكتبها تُوزن على الجهاز ولا تغادره. ولا '
        'يتصل بالإنترنت إلا حين تطلب تنزيل ديوان أو شرح من المكتبة، فيجلبه من '
        'مستودع المكتبة على GitHub دون أن يرسل شيئاً عنك.',
    'سجل الأبيات والأبيات المحفوظة والمظهر الذي تختاره تبقى على هاتفك وحده، '
        'ولك أن تمسح السجل من الإعدادات متى شئت.',
    'إذا شاركتَ نتيجة فأنت من يختار التطبيق الذي تُرسَل به، وما يُرسَل هو نصّ '
        'النتيجة وحده.',
  ];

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

  // المكتبة
  static const String libraryTab = 'المكتبة';
  static const String libraryTitle = 'المكتبة';
  static const String searchVerses = 'ابحث في الأبيات';
  static const String allEras = 'الكل';
  static const String onDevice = 'على جهازك';
  static const String downloadedDiwans = 'الدواوين المنزّلة';
  static const String coreDiwans = 'الدواوين الأساسية';
  static const String diwanDownloaded = 'نُزِّل';
  static const String open = 'افتح';
  static const String showAll = 'الكل';
  static const String toDownload = 'دواوين للتنزيل';
  static const String downloadOnce = 'تُنزَّل مرة واحدة، ثم تعمل بلا إنترنت.';
  static const String withCommentary = 'مع شرح';
  static const String downloading = 'يُنزَّل…';
  static const String downloadFailed = 'تعذّر التنزيل. اضغط لإعادة المحاولة.';
  static const String deleteDiwan = 'احذف الديوان من الجهاز';
  static const String diwanDeleted = 'حُذف الديوان من الجهاز';
  static const String died = 'ت';
  static const String hijri = 'هـ';
  static const String diwanOf = 'ديوان';
  static const String commentaryBy = 'مع شرح';
  static const String searchDiwan = 'ابحث في هذا الديوان';
  static const String poems = 'القصائد';
  static const String noPoemFound = 'لا قصيدة فيها ما تبحث عنه.';

  /// Under a poem: what a verse tapped offers. The commentary is named
  /// only where the sheet of a verse of the poem offers one.
  static const String verseHint = 'المس أي بيت لتزنه.';
  static const String verseHintWithCommentary =
      'المس أي بيت لتزنه أو تقرأ شرحه.';
  static const String sourceLabel = 'المصدر';
  static const String licenceLabel = 'الرخصة';
  static const String from = 'من';
  static const String weighVerse = 'زِن هذا البيت';
  static const String weighVerseLine = 'يفتحه في الميزان ويقترح تشكيله';
  static const String commentary = 'الشرح';
  static const String commentaryOf = 'شرح';
  static const String forThisVerse = 'لهذا البيت';
  static const String downloadCommentary = 'نزّل الشرح';
  static const String copyVerse = 'انسخ البيت';
  static const String verseCopied = 'نُسخ البيت';
  static const String shareVerse = 'شارك';
  static const String close = 'أغلق';
  static const String previousVerse = 'البيت السابق';
  static const String nextVerse = 'البيت التالي';
  static const String noCommentary = 'لم يشرح هذا البيت.';
  static const String exactWord = 'الكلمة نفسها';
  static const String withAffixes = 'مع السوابق واللواحق';
  static const String inDiwansOnDevice = 'في الدواوين التي على جهازك';
  static const String noResults = 'لا نتائج';
  static const String downloadMoreToSearch =
      'نزّل دواوين أخرى من المكتبة لتشملها نتائج البحث.';
  static const String librarySettings = 'المكتبة';
  static const String spaceUsed = 'المساحة التي تشغلها';
  static const String deleteDownloaded = 'احذف الدواوين المنزّلة';
  static const String deleteDownloadedQuestion =
      'أتحذف كل ما نزّلته من دواوين وشروح؟ تبقى الدواوين المضمّنة في التطبيق.';
  static const String downloadedDeleted = 'حُذفت الدواوين المنزّلة';
  static const String sourcesAndLicences = 'المصادر والتراخيص';
  static const String networkNote =
      'تنزيل الدواوين والشروح هو كل ما يفعله التطبيق بالإنترنت.';
  static const String downloadLabel = 'نزّل';
  static const String stopDownload = 'أوقف التنزيل';
  static const String retryDownload = 'أعد تنزيل';
}
