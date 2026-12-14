/// The two halves of a verse, as text; or one half on its own.
class VerseText {
  const VerseText(this.sadr, this.ajuz, {this.meter, this.isHalf = false});

  /// One half weighed on its own (شطر واحد): the line of a مشطور or a
  /// منهوك, or a sadr or an ajuz being composed. It is [sadr]; [ajuz] is
  /// empty.
  const VerseText.half(String half, {String? meter})
    : this(half, '', meter: meter, isHalf: true);

  final String sadr;
  final String ajuz;

  /// Whether this is one half on its own, and not a verse.
  final bool isHalf;

  /// The meter the verse is to be shown in when it scans in several: that
  /// of the reading the user adopted. Null: the one the engine ranks first.
  final String? meter;

  @override
  bool operator ==(Object other) =>
      other is VerseText &&
      other.sadr == sadr &&
      other.ajuz == ajuz &&
      other.meter == meter &&
      other.isHalf == isHalf;

  @override
  int get hashCode => Object.hash(sadr, ajuz, meter, isHalf);

  @override
  String toString() => isHalf ? sadr : '$sadr / $ajuz';
}
