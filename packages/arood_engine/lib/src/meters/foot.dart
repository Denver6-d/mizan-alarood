import 'change.dart';

/// The key of the unchanged variant of a foot.
const String salimKey = 'سالم';

/// One shape a foot can take.
class FootVariant {
  const FootVariant(this.name, this.symbols, [this.changes = const []]);

  /// The Arabic name of this shape (فعولُ، مستعلن ...).
  final String name;

  /// "/" for a moving letter, "0" for a sakin one.
  final String symbols;

  /// The changes that turn the base foot into this shape; empty when the
  /// foot is unchanged (سالم).
  final List<Change> changes;

  bool get isSalim => changes.isEmpty;

  /// The Arabic names of [changes].
  List<String> get changeNames => [for (final change in changes) change.label];

  /// How the meter tables refer to this variant: "سالم", "خبن", "خبن+قطع".
  String get key => isSalim ? salimKey : changeNames.join('+');

  @override
  String toString() => isSalim ? name : '$name ($key)';
}

/// A base foot (تفعيلة) with every shape it can take.
class Foot {
  const Foot(
    this.name,
    this.variants, {
    this.rareChanges = const [],
    this.salimCost = 0,
  });

  /// What a common change costs when candidates are ranked.
  static const int commonCost = 1;

  /// What a rare change costs.
  static const int rareCost = 3;

  /// The Arabic name of the base foot.
  final String name;

  final List<FootVariant> variants;

  /// Changes that are common elsewhere but rare in this foot.
  final List<Change> rareChanges;

  /// The cost of the unchanged foot: 0, except where the unchanged foot is
  /// itself what poets avoid.
  final int salimCost;

  /// The variant the tables call [key].
  FootVariant variant(String key) {
    for (final variant in variants) {
      if (variant.key == key) return variant;
    }
    throw StateError('The foot $name has no variant "$key".');
  }

  /// The ranking cost of [variant].
  ///
  /// Each change costs [commonCost], or [rareCost] when it is a rare zihaf.
  /// A variant that carries an illa is a shape its form requires, so every
  /// change in it counts as common.
  int costOf(FootVariant variant) {
    if (variant.isSalim) return salimCost;
    final hasIlla = variant.changes.any((c) => c.kind == ChangeKind.illa);
    var cost = 0;
    for (final change in variant.changes) {
      final rare = change.isRare || rareChanges.contains(change);
      cost += rare && !hasIlla ? rareCost : commonCost;
    }
    return cost;
  }

  @override
  String toString() => name;
}

/// The ten base feet.
abstract final class Feet {
  static const Foot faulun = Foot('فعولن', [
    FootVariant('فعولن', '//0/0'),
    FootVariant('فعولُ', '//0/', [Change.qabd]),
    FootVariant('فعَلْ', '//0', [Change.hadhf]),
    FootVariant('فعولْ', '//00', [Change.qasr]),
    FootVariant('فعْ', '/0', [Change.batr]),
  ]);

  static const Foot mafailun = Foot('مفاعيلن', [
    FootVariant('مفاعيلن', '//0/0/0'),
    FootVariant('مفاعلن', '//0//0', [Change.qabd]),
    FootVariant('مفاعيلُ', '//0/0/', [Change.kaff]),
    FootVariant('فعولن', '//0/0', [Change.hadhf]),
  ]);

  static const Foot failun = Foot('فاعلن', [
    FootVariant('فاعلن', '/0//0'),
    FootVariant('فعِلن', '///0', [Change.khabn]),
    FootVariant('فعْلن', '/0/0', [Change.tashith]),
    FootVariant('فعْلن', '/0/0', [Change.qat]),
    FootVariant('فاعلانْ', '/0//00', [Change.tadhyil]),
    FootVariant('فاعلاتن', '/0//0/0', [Change.tarfil]),
  ]);

  static const Foot mustafilun = Foot('مستفعلن', [
    FootVariant('مستفعلن', '/0/0//0'),
    FootVariant('متفعلن', '//0//0', [Change.khabn]),
    FootVariant('مستعلن', '/0///0', [Change.tayy]),
    FootVariant('متعلن', '////0', [Change.khabl]),
    FootVariant('مستفعلْ', '/0/0/0', [Change.qat]),
    FootVariant('فعولن', '//0/0', [Change.khabn, Change.qat]),
    FootVariant('مستفعلانْ', '/0/0//00', [Change.tadhyil]),
  ]);

  /// مستفع لن with a separated watad, as in الخفيف and المجتث.
  static const Foot mustafiLun = Foot(
    'مستفع لن',
    [
      FootVariant('مستفع لن', '/0/0//0'),
      FootVariant('متفع لن', '//0//0', [Change.khabn]),
      FootVariant('مستفعِ لُ', '/0/0//', [Change.kaff]),
      FootVariant('فعولن', '//0/0', [Change.khabn, Change.qasr]),
    ],
    rareChanges: [Change.kaff],
  );

  static const Foot mutafailun = Foot('متفاعلن', [
    FootVariant('متفاعلن', '///0//0'),
    FootVariant('متْفاعلن', '/0/0//0', [Change.idmar]),
    FootVariant('مفاعلن', '//0//0', [Change.waqs]),
    FootVariant('مفتعلن', '/0///0', [Change.khazl]),
    FootVariant('متفاعلْ', '///0/0', [Change.qat]),
    FootVariant('متْفاعلْ', '/0/0/0', [Change.idmar, Change.qat]),
    FootVariant('فعِلن', '///0', [Change.hadhadh]),
    FootVariant('فعْلن', '/0/0', [Change.hadhadh, Change.idmar]),
    FootVariant('متفاعلانْ', '///0//00', [Change.tadhyil]),
    FootVariant('متْفاعلانْ', '/0/0//00', [Change.idmar, Change.tadhyil]),
    FootVariant('متفاعلاتن', '///0//0/0', [Change.tarfil]),
    FootVariant('متْفاعلاتن', '/0/0//0/0', [Change.idmar, Change.tarfil]),
  ]);

  static const Foot mufaalatun = Foot('مفاعلتن', [
    FootVariant('مفاعلتن', '//0///0'),
    FootVariant('مفاعلْتن', '//0/0/0', [Change.asb]),
    FootVariant('مفاعتن', '//0//0', [Change.aql]),
    FootVariant('فعولن', '//0/0', [Change.qatf]),
  ]);

  static const Foot failatun = Foot('فاعلاتن', [
    FootVariant('فاعلاتن', '/0//0/0'),
    FootVariant('فعلاتن', '///0/0', [Change.khabn]),
    FootVariant('فاعلاتُ', '/0//0/', [Change.kaff]),
    FootVariant('فعلاتُ', '///0/', [Change.shakl]),
    FootVariant('فاعلن', '/0//0', [Change.hadhf]),
    FootVariant('فعِلن', '///0', [Change.hadhf, Change.khabn]),
    FootVariant('فاعلانْ', '/0//00', [Change.qasr]),
    FootVariant('فعلانْ', '///00', [Change.qasr, Change.khabn]),
    FootVariant('فالاتن', '/0/0/0', [Change.tashith]),
    FootVariant('فاعلاتانْ', '/0//0/00', [Change.tasbigh]),
    FootVariant('فعلاتانْ', '///0/00', [Change.tasbigh, Change.khabn]),
    FootVariant('فعْلن', '/0/0', [Change.batr]),
  ]);

  static const Foot mafulatu = Foot('مفعولاتُ', [
    FootVariant('مفعولاتُ', '/0/0/0/'),
    FootVariant('معولاتُ', '//0/0/', [Change.khabn]),
    FootVariant('مفعلاتُ', '/0//0/', [Change.tayy]),
    FootVariant('فاعلن', '/0//0', [Change.tayy, Change.kashf]),
    FootVariant('فاعلانْ', '/0//00', [Change.tayy, Change.waqf]),
    FootVariant('فعِلن', '///0', [Change.khabl, Change.kashf]),
    FootVariant('فعْلن', '/0/0', [Change.salm]),
    FootVariant('مفعولانْ', '/0/0/00', [Change.waqf]),
    FootVariant('مفعولن', '/0/0/0', [Change.kashf]),
    // In مشطور السريع only (the خبن of the تمام is not allowed with an
    // illa that already takes a letter).
    FootVariant('فعولانْ', '//0/00', [Change.khabn, Change.waqf]),
    FootVariant('فعولن', '//0/0', [Change.khabn, Change.kashf]),
  ], salimCost: Foot.rareCost);

  /// فاعلاتن with a separated watad, as in المضارع.
  static const Foot faiLatun = Foot('فاع لاتن', [
    FootVariant('فاع لاتن', '/0//0/0'),
  ]);

  static const List<Foot> all = [
    faulun,
    mafailun,
    failun,
    mustafilun,
    mustafiLun,
    mutafailun,
    mufaalatun,
    failatun,
    mafulatu,
    faiLatun,
  ];
}
