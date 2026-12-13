/// The two halves of a verse, as text.
class VerseText {
  const VerseText(this.sadr, this.ajuz, {this.meter});

  final String sadr;
  final String ajuz;

  /// The meter the verse is to be shown in when it scans in several: that
  /// of the reading the user adopted. Null: the one the engine ranks first.
  final String? meter;

  @override
  bool operator ==(Object other) =>
      other is VerseText &&
      other.sadr == sadr &&
      other.ajuz == ajuz &&
      other.meter == meter;

  @override
  int get hashCode => Object.hash(sadr, ajuz, meter);

  @override
  String toString() => '$sadr / $ajuz';
}
