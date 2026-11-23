import 'expense.dart';
import 'split.dart';
import 'split.dart' as rules show remainingCents;

/// State of the split section of the expense form. Pure Dart: it decides
/// the shares, what is left to assign and whether the form may be saved.
class SplitEditor {
  const SplitEditor({
    required this.mode,
    required this.totalCents,
    this.selected = const [],
    this.custom = const {},
  });

  final SplitMode mode;

  /// Null while the amount field is empty or invalid.
  final int? totalCents;

  /// Equal mode: participants in the order they were selected.
  final List<String> selected;

  /// Custom mode: amount per member, null when left empty. Map order is the
  /// order in which members are listed.
  final Map<String, int?> custom;

  SplitEditor copyWith({
    SplitMode? mode,
    int? Function()? totalCents,
    List<String>? selected,
    Map<String, int?>? custom,
  }) => SplitEditor(
    mode: mode ?? this.mode,
    totalCents: totalCents != null ? totalCents() : this.totalCents,
    selected: selected ?? this.selected,
    custom: custom ?? this.custom,
  );

  /// Adds [memberId] at the end of the selection, or removes it.
  SplitEditor toggle(String memberId) => copyWith(
    selected: selected.contains(memberId)
        ? [...selected.where((id) => id != memberId)]
        : [...selected, memberId],
  );

  SplitEditor withCustomAmount(String memberId, int? cents) =>
      copyWith(custom: {...custom, memberId: cents});

  List<SplitShare> get _customShares => [
    for (final MapEntry(key: id, value: cents) in custom.entries)
      if (cents != null) SplitShare(id, cents),
  ];

  /// The shares to save and preview, or an empty list while incomplete.
  List<SplitShare> get shares {
    final total = totalCents;
    if (total == null || total <= 0) return const [];
    try {
      return switch (mode) {
        SplitMode.equal => splitEqually(
          totalCents: total,
          participantIds: selected,
        ),
        SplitMode.custom => buildCustomSplit(
          totalCents: total,
          shares: _customShares,
        ),
      };
    } on InvalidSplitException {
      return const [];
    }
  }

  /// Custom mode: total minus what was typed (negative when it exceeds).
  int? get remainingCents => switch (totalCents) {
    final total? => rules.remainingCents(
      totalCents: total,
      shares: _customShares,
    ),
    null => null,
  };

  /// The form saves only with a valid split that adds up to the total.
  bool get canSave => shares.isNotEmpty;
}
