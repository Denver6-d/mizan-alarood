/// Character constants and classes used by the engine.
library;

const String fathatan = '\u064B';
const String dammatan = '\u064C';
const String kasratan = '\u064D';
const String fatha = '\u064E';
const String damma = '\u064F';
const String kasra = '\u0650';
const String shadda = '\u0651';
const String sukun = '\u0652';
const String maddahAbove = '\u0653';
const String hamzaAbove = '\u0654';
const String hamzaBelow = '\u0655';
const String daggerAlif = '\u0670';
const String tatweel = '\u0640';

const String alif = 'ا';
const String alifWasla = 'ٱ';
const String alifMadda = 'آ';
const String alifHamzaAbove = 'أ';
const String alifHamzaBelow = 'إ';
const String wawHamza = 'ؤ';
const String yaHamza = 'ئ';
const String hamza = 'ء';
const String alifMaqsura = 'ى';
const String taMarbuta = 'ة';

/// Letters that assimilate the lam of the definite article.
const Set<String> sunLetters = {
  'ت', 'ث', 'د', 'ذ', 'ر', 'ز', 'س', //
  'ش', 'ص', 'ض', 'ط', 'ظ', 'ل', 'ن',
};

/// One-letter particles written attached to the following word.
const Set<String> cliticLetters = {'أ', 'و', 'ف', 'ب', 'ك', 'ل'};

/// First radicals that absorb the ta of form VIII (اتقى، ادعى، اطلع ...).
const Set<String> assimilatedTaLetters = {
  'ت', 'ث', 'د', 'ذ', 'ز', 'ص', 'ض', 'ط', 'ظ', //
};

bool isArabicLetter(int codePoint) =>
    (codePoint >= 0x0621 && codePoint <= 0x063A) ||
    (codePoint >= 0x0641 && codePoint <= 0x064A) ||
    codePoint == 0x0671;

/// Marks the engine understands: harakat, tanween, shadda, sukun, dagger alif
/// and the combining madda/hamza.
bool isArabicMark(int codePoint) =>
    (codePoint >= 0x064B && codePoint <= 0x0655) || codePoint == 0x0670;
