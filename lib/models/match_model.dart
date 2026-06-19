class MatchModel {
  final String id;
  final String stage;
  final String label;
  final String teamAId;
  final String teamBId;
  final DateTime matchDate;
  int? scoreA;
  int? scoreB;
  String? winnerTeamId;

  MatchModel({
    required this.id,
    required this.stage,
    required this.label,
    required this.teamAId,
    required this.teamBId,
    required this.matchDate,
    this.scoreA,
    this.scoreB,
    this.winnerTeamId,
  });

  bool get played => scoreA != null && scoreB != null;
  bool get isToday {
    final now = DateTime.now();
    return matchDate.year == now.year && matchDate.month == now.month && matchDate.day == now.day;
  }
  bool get isUpcoming => DateTime.now().isBefore(matchDate);
  bool get isPast => DateTime.now().isAfter(matchDate);

  MatchModel copyWith({
    int? scoreA,
    int? scoreB,
    String? winnerTeamId,
  }) {
    return MatchModel(
      id: id,
      stage: stage,
      label: label,
      teamAId: teamAId,
      teamBId: teamBId,
      matchDate: matchDate,
      scoreA: scoreA ?? this.scoreA,
      scoreB: scoreB ?? this.scoreB,
      winnerTeamId: winnerTeamId ?? this.winnerTeamId,
    );
  }
}