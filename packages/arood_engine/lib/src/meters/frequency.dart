import 'meter.dart';

/// How common each meter is in classical poetry: the number of poems in it
/// among the 18,357 poems whose meter the editors recorded («البحر : ...»),
/// in the 116 diwans that record meters of the 150 the app's library is
/// built from (OpenITI release v2025.1.9, the versions of
/// tool/library/sources.lock.json). By the number of the meter in the
/// circles of al-Khalil.
///
/// The published counts agree on the head of the order and stop there:
/// Vadet (1955), on some 2,300 early poems, has الطويل 50%, الكامل 18%,
/// الوافر 14%, البسيط 11%, الرجز with السريع 3%, المتقارب 2.4%, and the other
/// ten meters together 2% (in Golston and Riad, "The phonology of Classical
/// Arabic meter", Linguistics 35 (1997), pp. 120-121).
const Map<int, int> _poems = {
  1: 4887, // الطويل
  2: 96, // المديد
  3: 2900, // البسيط
  4: 1823, // الوافر
  5: 3195, // الكامل
  6: 141, // الهزج
  7: 571, // الرجز
  8: 670, // الرمل
  9: 1013, // السريع
  10: 581, // المنسرح
  11: 1427, // الخفيف
  12: 2, // المضارع
  13: 6, // المقتضب
  14: 194, // المجتث
  15: 845, // المتقارب
  16: 6, // المتدارك
};

/// The number of poems in [meter] in the count above.
int meterFrequency(Meter meter) => _poems[meter.number]!;

/// Orders two meters by how common they are, the more common first; the
/// rank of the meter settles an equal count.
int compareByFrequency(Meter a, Meter b) {
  final order = meterFrequency(b).compareTo(meterFrequency(a));
  return order != 0 ? order : a.rank.compareTo(b.rank);
}
