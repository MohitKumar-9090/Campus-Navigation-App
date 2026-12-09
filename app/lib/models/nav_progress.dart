/// Turn direction used by the live navigation banner.
enum NavTurnKind {
  straight,
  slightLeft,
  slightRight,
  left,
  right,
  uturn,
  arrive;

  /// Best-effort read of the backend instruction text.
  static NavTurnKind fromInstruction(String instruction) {
    final text = instruction.toLowerCase();
    if (text.contains('arrive') || text.contains('destination')) {
      return NavTurnKind.arrive;
    }
    if (text.contains('slight left')) {
      return NavTurnKind.slightLeft;
    }
    if (text.contains('slight right')) {
      return NavTurnKind.slightRight;
    }
    if (text.contains('u-turn') || text.contains('uturn') || text.contains('turn back')) {
      return NavTurnKind.uturn;
    }
    if (text.contains('left')) {
      return NavTurnKind.left;
    }
    if (text.contains('right')) {
      return NavTurnKind.right;
    }
    return NavTurnKind.straight;
  }
}

/// One live progress message from the Three.js navigation engine.
///
/// The viewer sends these on the `NavigationChannel` about six times a second.
class NavProgress {
  const NavProgress({
    required this.remainingMeters,
    required this.remainingSeconds,
    required this.currentSegmentIndex,
    required this.nextInstruction,
    required this.distanceToNextTurn,
    required this.arrived,
  });

  final double remainingMeters;
  final int remainingSeconds;
  final int currentSegmentIndex;
  final String nextInstruction;
  final double distanceToNextTurn;
  final bool arrived;

  factory NavProgress.fromJson(Map<String, dynamic> json) => NavProgress(
        remainingMeters: (json['remainingMeters'] as num?)?.toDouble() ?? 0,
        remainingSeconds: (json['remainingSeconds'] as num?)?.toInt() ?? 0,
        currentSegmentIndex:
            (json['currentSegmentIndex'] as num?)?.toInt() ?? 0,
        nextInstruction: json['nextInstruction'] as String? ?? '',
        distanceToNextTurn:
            (json['distanceToNextTurn'] as num?)?.toDouble() ?? 0,
        arrived: json['arrived'] as bool? ?? false,
      );
}
