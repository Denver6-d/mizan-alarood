/// The two halves of a verse, as text.
class VerseText {
  const VerseText(this.sadr, this.ajuz);

  final String sadr;
  final String ajuz;

  @override
  bool operator ==(Object other) =>
      other is VerseText && other.sadr == sadr && other.ajuz == ajuz;

  @override
  int get hashCode => Object.hash(sadr, ajuz);

  @override
  String toString() => '$sadr / $ajuz';
}
