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
  static const String incompleteTashkeel =
      'البيت غير مشكول كاملاً، فقد تكون النتيجة غير دقيقة';
  static const String brokenVerse = 'في البيت كسر';
  static const String nearestMeter = 'الأقرب';
  static const String meter = 'البحر';
  static const String arud = 'العروض';
  static const String darb = 'الضرب';
  static const String musarra = 'مصرّع';
  static const String alsoPossible = 'ويحتمل';
  static const String scansionOf = 'تقطيع';
  static const String arudiWriting = 'الكتابة العروضية';
  static const String expected = 'المنتظر';
  static const String found = 'الموجود';
  static const String noLetters = '—';
  static const String changeSeparator = '، ';
  static const String notes = 'ملاحظات';

  // القافية
  static const String qafiya = 'القافية';
  static const String rawi = 'الرويّ';
  static const String wasl = 'الوصل';
  static const String khuruj = 'الخروج';
  static const String ridf = 'الردف';
  static const String tasis = 'التأسيس';
  static const String dakhil = 'الدخيل';
  static const String mutlaqa = 'مطلقة';
  static const String muqayyada = 'مقيدة';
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
  static const String mnemonic = 'مفتاح البحر';
  static const String hashw = 'الحشو';
  static const String unchanged = 'سالم';
  static const String singleLine = 'شطر واحد';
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
