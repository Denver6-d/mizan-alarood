/// The sixteen meters, each with its forms, the feet of its حشو and the
/// عروض/ضرب pairings.
///
/// A [Slot] names a base foot and the variants allowed in that position, in
/// the notation of the foot table: "سالم", "خبن", "خبن+قطع".
library;

import 'foot.dart';
import 'meter.dart';

const String _tam = 'تام';
const String _majzu = 'مجزوء';
const String _mashtur = 'مشطور';
const String _manhuk = 'منهوك';

/// مستفعلن in the حشو.
const Slot _z = Slot(Feet.mustafilun, ['سالم', 'خبن', 'طي', 'خبل']);

/// فاعلاتن in the حشو.
const Slot _f = Slot(Feet.failatun, ['سالم', 'خبن', 'كف', 'شكل']);

/// فاعلن in المتدارك.
const Slot _r = Slot(Feet.failun, ['سالم', 'خبن', 'تشعيث']);

/// متفاعلن in the حشو.
const Slot _k = Slot(Feet.mutafailun, ['سالم', 'إضمار', 'وقص', 'خزل']);

const Slot _faulunHashw = Slot(Feet.faulun, ['سالم', 'قبض']);
const Slot _failunHashw = Slot(Feet.failun, ['سالم', 'خبن']);
const Slot _mufaalatunHashw = Slot(Feet.mufaalatun, ['سالم', 'عصب', 'عقل']);
const Slot _mustafiLunHashw = Slot(Feet.mustafiLun, ['سالم', 'خبن', 'كف']);

/// The meters in the traditional order of the circles.
const List<Meter> meters = [
  Meter(
    1,
    'الطويل',
    rank: 1,
    forms: [
      MeterForm(
        _tam,
        hashw: [
          _faulunHashw,
          Slot(Feet.mafailun, ['سالم', 'قبض', 'كف']),
          _faulunHashw,
        ],
        aruds: [
          ArudGroup(Slot(Feet.mafailun, ['قبض']), [
            Slot(Feet.mafailun, ['سالم']),
            Slot(Feet.mafailun, ['قبض']),
            Slot(Feet.mafailun, ['حذف']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    2,
    'المديد',
    rank: 13,
    forms: [
      MeterForm(
        _majzu,
        hashw: [_f, _failunHashw],
        aruds: [
          ArudGroup(Slot(Feet.failatun, ['سالم', 'خبن']), [
            Slot(Feet.failatun, ['سالم', 'خبن']),
          ]),
          ArudGroup(Slot(Feet.failatun, ['حذف']), [
            Slot(Feet.failatun, ['قصر']),
            Slot(Feet.failatun, ['حذف']),
            Slot(Feet.failatun, ['بتر']),
          ]),
          ArudGroup(Slot(Feet.failatun, ['حذف+خبن']), [
            Slot(Feet.failatun, ['حذف+خبن']),
            Slot(Feet.failatun, ['بتر']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    3,
    'البسيط',
    rank: 3,
    forms: [
      MeterForm(
        _tam,
        hashw: [_z, _failunHashw, _z],
        aruds: [
          ArudGroup(Slot(Feet.failun, ['خبن']), [
            Slot(Feet.failun, ['خبن']),
            Slot(Feet.failun, ['قطع']),
          ]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_z, _failunHashw],
        aruds: [
          ArudGroup(Slot(Feet.mustafilun, ['سالم', 'خبن', 'طي']), [
            Slot(Feet.mustafilun, ['تذييل']),
            Slot(Feet.mustafilun, ['سالم', 'خبن', 'طي']),
            Slot(Feet.mustafilun, ['قطع']),
          ]),
          // With خبن+قطع on both sides this is مخلع البسيط.
          ArudGroup(Slot(Feet.mustafilun, ['قطع', 'خبن+قطع']), [
            Slot(Feet.mustafilun, ['قطع', 'خبن+قطع']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    4,
    'الوافر',
    rank: 4,
    forms: [
      MeterForm(
        _tam,
        hashw: [_mufaalatunHashw, _mufaalatunHashw],
        aruds: [
          ArudGroup(Slot(Feet.mufaalatun, ['قطف']), [
            Slot(Feet.mufaalatun, ['قطف']),
          ]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_mufaalatunHashw],
        aruds: [
          ArudGroup(Slot(Feet.mufaalatun, ['سالم', 'عصب']), [
            Slot(Feet.mufaalatun, ['سالم']),
            Slot(Feet.mufaalatun, ['عصب']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    5,
    'الكامل',
    rank: 2,
    forms: [
      MeterForm(
        _tam,
        hashw: [_k, _k],
        aruds: [
          ArudGroup(_k, [
            _k,
            Slot(Feet.mutafailun, ['قطع', 'إضمار+قطع']),
            Slot(Feet.mutafailun, ['حذذ+إضمار']),
          ]),
          ArudGroup(Slot(Feet.mutafailun, ['حذذ', 'حذذ+إضمار']), [
            Slot(Feet.mutafailun, ['حذذ']),
            Slot(Feet.mutafailun, ['حذذ+إضمار']),
          ]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_k],
        aruds: [
          ArudGroup(_k, [
            Slot(Feet.mutafailun, ['ترفيل', 'إضمار+ترفيل']),
            Slot(Feet.mutafailun, ['تذييل', 'إضمار+تذييل']),
            _k,
            Slot(Feet.mutafailun, ['قطع', 'إضمار+قطع']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    6,
    'الهزج',
    rank: 12,
    forms: [
      MeterForm(
        _majzu,
        hashw: [
          Slot(Feet.mafailun, ['سالم', 'كف', 'قبض']),
        ],
        aruds: [
          ArudGroup(Slot(Feet.mafailun, ['سالم', 'كف']), [
            Slot(Feet.mafailun, ['سالم']),
            Slot(Feet.mafailun, ['حذف']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    7,
    'الرجز',
    rank: 6,
    forms: [
      MeterForm(
        _tam,
        hashw: [_z, _z],
        aruds: [
          ArudGroup(_z, [
            _z,
            Slot(Feet.mustafilun, ['قطع', 'خبن+قطع']),
          ]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_z],
        aruds: [
          ArudGroup(_z, [_z]),
        ],
      ),
      MeterForm(_mashtur, hashw: [_z, _z], finals: [_z]),
      MeterForm(_manhuk, hashw: [_z], finals: [_z]),
    ],
  ),
  Meter(
    8,
    'الرمل',
    rank: 7,
    forms: [
      MeterForm(
        _tam,
        hashw: [_f, _f],
        aruds: [
          ArudGroup(Slot(Feet.failatun, ['حذف', 'حذف+خبن']), [
            Slot(Feet.failatun, ['سالم', 'خبن']),
            Slot(Feet.failatun, ['قصر', 'قصر+خبن']),
            Slot(Feet.failatun, ['حذف', 'حذف+خبن']),
          ]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_f],
        aruds: [
          ArudGroup(Slot(Feet.failatun, ['سالم', 'خبن']), [
            Slot(Feet.failatun, ['تسبيغ', 'تسبيغ+خبن']),
            Slot(Feet.failatun, ['سالم', 'خبن']),
            Slot(Feet.failatun, ['حذف', 'حذف+خبن']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    9,
    'السريع',
    rank: 9,
    forms: [
      MeterForm(
        _tam,
        hashw: [_z, _z],
        aruds: [
          ArudGroup(Slot(Feet.mafulatu, ['طي+كشف']), [
            Slot(Feet.mafulatu, ['طي+وقف']),
            Slot(Feet.mafulatu, ['طي+كشف']),
            Slot(Feet.mafulatu, ['صلم']),
          ]),
          ArudGroup(Slot(Feet.mafulatu, ['خبل+كشف']), [
            Slot(Feet.mafulatu, ['خبل+كشف']),
          ]),
        ],
      ),
      // الخبن is allowed in the last foot of the مشطور: «يا ربِّ إن أخطأتُ
      // أو نسيتُ» ends in فعولن (al-Damamini, al-ʿUyun al-ghamiza).
      MeterForm(
        _mashtur,
        hashw: [_z, _z],
        finals: [
          Slot(Feet.mafulatu, ['وقف', 'خبن+وقف']),
          Slot(Feet.mafulatu, ['كشف', 'خبن+كشف']),
        ],
      ),
    ],
  ),
  Meter(
    10,
    'المنسرح',
    rank: 10,
    forms: [
      MeterForm(
        _tam,
        hashw: [
          _z,
          Slot(Feet.mafulatu, ['خبن', 'طي', 'سالم']),
        ],
        aruds: [
          ArudGroup(Slot(Feet.mustafilun, ['سالم', 'طي', 'خبن']), [
            Slot(Feet.mustafilun, ['طي']),
          ]),
        ],
      ),
      MeterForm(
        _manhuk,
        hashw: [_z],
        finals: [
          Slot(Feet.mafulatu, ['وقف']),
          Slot(Feet.mafulatu, ['كشف']),
        ],
      ),
    ],
  ),
  Meter(
    11,
    'الخفيف',
    rank: 5,
    forms: [
      MeterForm(
        _tam,
        hashw: [_f, _mustafiLunHashw],
        aruds: [
          ArudGroup(Slot(Feet.failatun, ['سالم', 'خبن', 'تشعيث']), [
            Slot(Feet.failatun, ['سالم', 'خبن', 'تشعيث']),
            Slot(Feet.failatun, ['حذف', 'حذف+خبن']),
          ]),
          ArudGroup(Slot(Feet.failatun, ['حذف', 'حذف+خبن']), [
            Slot(Feet.failatun, ['حذف', 'حذف+خبن']),
          ]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_f],
        aruds: [
          ArudGroup(Slot(Feet.mustafiLun, ['سالم', 'خبن']), [
            Slot(Feet.mustafiLun, ['سالم', 'خبن']),
            Slot(Feet.mustafiLun, ['خبن+قصر']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    12,
    'المضارع',
    rank: 16,
    forms: [
      MeterForm(
        _majzu,
        // Never سالم: the ya and the nun of مفاعيلن are in مراقبة.
        hashw: [
          Slot(Feet.mafailun, ['قبض', 'كف']),
        ],
        aruds: [
          ArudGroup(Slot(Feet.faiLatun, ['سالم']), [
            Slot(Feet.faiLatun, ['سالم']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    13,
    'المقتضب',
    rank: 15,
    forms: [
      MeterForm(
        _majzu,
        // Never سالم: the fa and the waw of مفعولاتُ are in مراقبة.
        hashw: [
          Slot(Feet.mafulatu, ['خبن', 'طي']),
        ],
        aruds: [
          ArudGroup(Slot(Feet.mustafilun, ['طي']), [
            Slot(Feet.mustafilun, ['طي']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    14,
    'المجتث',
    rank: 14,
    forms: [
      MeterForm(
        _majzu,
        hashw: [_mustafiLunHashw],
        aruds: [
          ArudGroup(Slot(Feet.failatun, ['سالم', 'خبن', 'تشعيث']), [
            Slot(Feet.failatun, ['سالم', 'خبن', 'تشعيث']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    15,
    'المتقارب',
    rank: 8,
    forms: [
      MeterForm(
        _tam,
        hashw: [_faulunHashw, _faulunHashw, _faulunHashw],
        aruds: [
          ArudGroup(Slot(Feet.faulun, ['سالم', 'قبض', 'حذف']), [
            Slot(Feet.faulun, ['سالم']),
            Slot(Feet.faulun, ['قصر']),
            Slot(Feet.faulun, ['حذف']),
            Slot(Feet.faulun, ['بتر']),
          ]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_faulunHashw, _faulunHashw],
        aruds: [
          ArudGroup(Slot(Feet.faulun, ['حذف']), [
            Slot(Feet.faulun, ['حذف']),
            Slot(Feet.faulun, ['بتر']),
          ]),
        ],
      ),
    ],
  ),
  Meter(
    16,
    'المتدارك',
    rank: 11,
    forms: [
      MeterForm(
        _tam,
        hashw: [_r, _r, _r],
        aruds: [
          ArudGroup(_r, [_r]),
        ],
      ),
      MeterForm(
        _majzu,
        hashw: [_r, _r],
        aruds: [
          ArudGroup(_r, [
            Slot(Feet.failun, ['ترفيل']),
            Slot(Feet.failun, ['تذييل']),
            _r,
          ]),
        ],
      ),
    ],
  ),
];
