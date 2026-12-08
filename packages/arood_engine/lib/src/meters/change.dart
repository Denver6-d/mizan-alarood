/// The two families of changes a foot can undergo.
enum ChangeKind {
  /// A change to the second letter of a sabab. It comes and goes from one
  /// verse to the next.
  zihaf,

  /// A change to the end of the last foot of a half. A form that has it has
  /// it in every verse.
  illa,
}

/// The named changes (زحافات وعلل) used by the meter tables.
enum Change {
  khabn('خبن'),
  tayy('طي'),
  khabl('خبل', isRare: true),
  qabd('قبض'),
  kaff('كف'),
  shakl('شكل', isRare: true),
  idmar('إضمار'),
  waqs('وقص', isRare: true),
  khazl('خزل', isRare: true),
  asb('عصب'),
  aql('عقل', isRare: true),
  tashith('تشعيث', kind: ChangeKind.illa),
  hadhf('حذف', kind: ChangeKind.illa),
  qat('قطع', kind: ChangeKind.illa),
  qasr('قصر', kind: ChangeKind.illa),
  batr('بتر', kind: ChangeKind.illa),
  qatf('قطف', kind: ChangeKind.illa),
  hadhadh('حذذ', kind: ChangeKind.illa),
  salm('صلم', kind: ChangeKind.illa),
  kashf('كشف', kind: ChangeKind.illa),
  waqf('وقف', kind: ChangeKind.illa),
  tadhyil('تذييل', kind: ChangeKind.illa),
  tarfil('ترفيل', kind: ChangeKind.illa),
  tasbigh('تسبيغ', kind: ChangeKind.illa);

  const Change(this.label, {this.kind = ChangeKind.zihaf, this.isRare = false});

  /// The Arabic name of the change.
  final String label;

  final ChangeKind kind;

  /// A zihaf that poets avoid. It weighs more when candidates are ranked.
  final bool isRare;
}
