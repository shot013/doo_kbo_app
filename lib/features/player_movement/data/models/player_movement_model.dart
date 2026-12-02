import '../../domain/entities/player_movement.dart';
import '../../domain/entities/player_movements.dart';

final class PlayerMovementModel extends PlayerMovement {
  const PlayerMovementModel({
    required super.id,
    required super.date,
    required super.teamCode,
    required super.direction,
    required super.type,
    required super.playerName,
    required super.position,
    required super.otherTeamCode,
    required super.major,
    required super.detail,
    super.category,
  });

  factory PlayerMovementModel.fromJson(Map<String, dynamic> json) {
    return PlayerMovementModel(
      id: json['id'] as String,
      date: json['date'] as String,
      teamCode: json['teamCode'] as String,
      direction: _direction(json['direction'] as String?),
      type: _type(json['type'] as String?),
      playerName: json['playerName'] as String,
      position: json['position'] as String?,
      otherTeamCode: json['otherTeamCode'] as String?,
      major: json['major'] as bool? ?? false,
      detail: json['detail'] as String?,
      category: json['category'] as String?,
    );
  }

  static MovementDirection? _direction(String? value) => switch (value) {
    'in' => MovementDirection.incoming,
    'stay' => MovementDirection.stay,
    'out' => MovementDirection.outgoing,
    _ => null,
  };

  static MovementType _type(String? value) => switch (value) {
    'fa' => MovementType.fa,
    'trade' => MovementType.trade,
    'second_draft' => MovementType.secondDraft,
    'compensation' => MovementType.compensation,
    'release' => MovementType.release,
    'voluntary_retire' => MovementType.voluntaryRetire,
    'military' => MovementType.military,
    'registration' => MovementType.registration,
    'reinstatement' => MovementType.reinstatement,
    'rehab' => MovementType.rehab,
    'fa_eligible' => MovementType.faEligible,
    _ => MovementType.other,
  };
}

final class PlayerMovementsModel extends PlayerMovements {
  const PlayerMovementsModel({
    required super.seasonYear,
    required super.lastScrapedAt,
    required super.movements,
  });

  factory PlayerMovementsModel.fromJson(Map<String, dynamic> json) {
    final movements = json['movements'] as List<dynamic>? ?? const [];
    final scraped = json['lastScrapedAt'] as String?;
    return PlayerMovementsModel(
      seasonYear: json['seasonYear'] as int,
      lastScrapedAt: scraped == null ? null : DateTime.tryParse(scraped),
      movements: [
        for (final item in movements)
          PlayerMovementModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }
}
