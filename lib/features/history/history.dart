/// The verses analyzed last, kept on the device.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/preferences.dart';

/// One verse of the history.
class HistoryEntry {
  const HistoryEntry({
    required this.sadr,
    required this.ajuz,
    required this.headline,
    required this.fits,
    this.meter,
    this.isHalf = false,
  });

  final String sadr;
  final String ajuz;

  /// The meter the verse was shown in; null when it is broken. Entries
  /// kept before it was recorded have none: their [headline] is it.
  final String? meter;

  /// One half weighed on its own ([ajuz] empty): it reopens as one.
  final bool isHalf;

  /// The meter to reopen the verse in.
  String? get shownIn => fits ? (meter ?? headline) : null;

  /// What was found: the name of the meter, or that the verse is broken.
  final String headline;

  /// Whether the verse fits a meter.
  final bool fits;

  /// Two entries are the same verse when both halves match, weighed the
  /// same way.
  bool isSameVerse(HistoryEntry other) =>
      other.sadr == sadr && other.ajuz == ajuz && other.isHalf == isHalf;

  Map<String, Object> toJson() => {
    'sadr': sadr,
    'ajuz': ajuz,
    'headline': headline,
    'fits': fits,
    'meter': ?meter,
    if (isHalf) 'mode': 'half',
  };

  /// Null when [json] is not an entry.
  static HistoryEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final sadr = json['sadr'];
    final ajuz = json['ajuz'];
    final headline = json['headline'];
    final fits = json['fits'];
    final meter = json['meter'];
    if (sadr is! String || ajuz is! String || headline is! String) return null;
    return HistoryEntry(
      sadr: sadr,
      ajuz: ajuz,
      headline: headline,
      fits: fits is bool && fits,
      meter: meter is String ? meter : null,
      isHalf: json['mode'] == 'half',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HistoryEntry &&
      isSameVerse(other) &&
      other.headline == headline &&
      other.fits == fits &&
      other.meter == meter;

  @override
  int get hashCode => Object.hash(sadr, ajuz, headline, fits, meter, isHalf);

  @override
  String toString() =>
      'HistoryEntry(${isHalf ? sadr : '$sadr / $ajuz'}: $headline)';
}

/// The rules of the list, apart from where it is kept.
abstract final class HistoryList {
  /// The most verses the history holds.
  static const int capacity = 20;

  /// [entries] with [entry] put first. A verse that was already there moves
  /// to the front, and the oldest entries beyond [capacity] are dropped.
  static List<HistoryEntry> add(
    List<HistoryEntry> entries,
    HistoryEntry entry,
  ) {
    final rest = entries.where((other) => !other.isSameVerse(entry));
    return [entry, ...rest].take(capacity).toList();
  }

  /// [entries] without the verse of [entry].
  static List<HistoryEntry> remove(
    List<HistoryEntry> entries,
    HistoryEntry entry,
  ) => [
    for (final other in entries)
      if (!other.isSameVerse(entry)) other,
  ];
}

/// Reads and writes the history in the preferences.
class HistoryStore {
  const HistoryStore(this._preferences);

  final SharedPreferences _preferences;

  /// The saved entries, newest first. Anything unreadable is left out.
  List<HistoryEntry> load() {
    final raw = _preferences.getString(PreferenceKeys.history);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [for (final item in decoded) ?HistoryEntry.fromJson(item)]
          .take(HistoryList.capacity)
          .toList();
    } on FormatException {
      return const [];
    }
  }

  Future<void> save(List<HistoryEntry> entries) => _preferences.setString(
    PreferenceKeys.history,
    jsonEncode([for (final entry in entries) entry.toJson()]),
  );

  Future<void> clear() => _preferences.remove(PreferenceKeys.history);
}

/// The history shown on the input screen, newest first.
final historyProvider = NotifierProvider<HistoryController, List<HistoryEntry>>(
  HistoryController.new,
);

class HistoryController extends Notifier<List<HistoryEntry>> {
  HistoryStore get _store => HistoryStore(ref.read(sharedPreferencesProvider));

  @override
  List<HistoryEntry> build() => _store.load();

  /// Puts [entry] at the top.
  void record(HistoryEntry entry) {
    state = HistoryList.add(state, entry);
    _store.save(state);
  }

  void remove(HistoryEntry entry) {
    state = HistoryList.remove(state, entry);
    _store.save(state);
  }

  void clear() {
    state = const [];
    _store.clear();
  }
}
