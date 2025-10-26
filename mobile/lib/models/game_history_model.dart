/// Model representing a game in the user's history
class GameHistory {
  final String id;
  final String playerX;
  final String playerO;
  final List<String> boardState;
  final String status;
  final String? winner;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isWinner;
  final bool isDraw;

  GameHistory({
    required this.id,
    required this.playerX,
    required this.playerO,
    required this.boardState,
    required this.status,
    this.winner,
    required this.createdAt,
    required this.updatedAt,
    required this.isWinner,
    required this.isDraw,
  });

  /// Creates a GameHistory instance from a Map (API response)
  factory GameHistory.fromMap(Map<String, dynamic> map) {
    return GameHistory(
      id: map['id'] as String,
      playerX: map['playerX'] as String,
      playerO: map['playerO'] as String,
      boardState: List<String>.from(map['boardState'] as List),
      status: map['status'] as String,
      winner: map['winner'] as String?,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      isWinner: map['isWinner'] as bool? ?? false,
      isDraw: map['isDraw'] as bool? ?? false,
    );
  }

  /// Helper method to parse date from various formats
  static DateTime _parseDate(dynamic date) {
    if (date is DateTime) {
      return date;
    } else if (date is String) {
      return DateTime.parse(date);
    } else if (date is int) {
      return DateTime.fromMillisecondsSinceEpoch(date);
    } else {
      return DateTime.now();
    }
  }

  /// Converts GameHistory to a Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'playerX': playerX,
      'playerO': playerO,
      'boardState': boardState,
      'status': status,
      'winner': winner,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isWinner': isWinner,
      'isDraw': isDraw,
    };
  }

  /// Returns the result as a readable string
  String get resultText {
    if (isDraw) {
      return 'Draw';
    } else if (isWinner) {
      return 'Victory';
    } else {
      return 'Defeat';
    }
  }

  /// Returns true if the game was lost
  bool get isLoss => !isWinner && !isDraw;
}


