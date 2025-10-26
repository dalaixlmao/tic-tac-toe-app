/// Model representing a game in the user's history
class GameHistory {
  final String id;
  final String playerX;
  final String playerO;
  final String? playerXUsername;
  final String? playerOUsername;
  final List<String> boardState;
  final String status;
  final String? winner;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isWinner;
  final bool isDraw;
  final int playerXRatingChange;
  final int playerORatingChange;
  final int ratingChange;

  GameHistory({
    required this.id,
    required this.playerX,
    required this.playerO,
    this.playerXUsername,
    this.playerOUsername,
    required this.boardState,
    required this.status,
    this.winner,
    required this.createdAt,
    required this.updatedAt,
    required this.isWinner,
    required this.isDraw,
    required this.playerXRatingChange,
    required this.playerORatingChange,
    required this.ratingChange,
  });

  /// Creates a GameHistory instance from a Map (API response)
  factory GameHistory.fromMap(Map<String, dynamic> map) {
    return GameHistory(
      id: map['id'] as String,
      playerX: map['playerX'] as String,
      playerO: map['playerO'] as String,
      playerXUsername: map['playerXUsername'] as String?,
      playerOUsername: map['playerOUsername'] as String?,
      boardState: List<String>.from(map['boardState'] as List),
      status: map['status'] as String,
      winner: map['winner'] as String?,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      isWinner: map['isWinner'] as bool? ?? false,
      isDraw: map['isDraw'] as bool? ?? false,
      playerXRatingChange: map['playerXRatingChange'] as int? ?? 0,
      playerORatingChange: map['playerORatingChange'] as int? ?? 0,
      ratingChange: map['ratingChange'] as int? ?? 0,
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
      'playerXUsername': playerXUsername,
      'playerOUsername': playerOUsername,
      'boardState': boardState,
      'status': status,
      'winner': winner,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isWinner': isWinner,
      'isDraw': isDraw,
      'playerXRatingChange': playerXRatingChange,
      'playerORatingChange': playerORatingChange,
      'ratingChange': ratingChange,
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

  /// Creates a copy of this GameHistory with updated username fields
  GameHistory copyWithUsernames({
    String? playerXUsername,
    String? playerOUsername,
  }) {
    return GameHistory(
      id: id,
      playerX: playerX,
      playerO: playerO,
      playerXUsername: playerXUsername ?? this.playerXUsername,
      playerOUsername: playerOUsername ?? this.playerOUsername,
      boardState: boardState,
      status: status,
      winner: winner,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isWinner: isWinner,
      isDraw: isDraw,
      playerXRatingChange: playerXRatingChange,
      playerORatingChange: playerORatingChange,
      ratingChange: ratingChange,
    );
  }

  /// Returns the display name for Player X (username if available, otherwise userId)
  String get playerXDisplayName => playerXUsername ?? _truncateUserId(playerX);

  /// Returns the display name for Player O (username if available, otherwise userId)
  String get playerODisplayName => playerOUsername ?? _truncateUserId(playerO);

  /// Helper method to truncate user ID for display
  static String _truncateUserId(String userId) {
    return userId.length > 8 ? '${userId.substring(0, 8)}...' : userId;
  }
}
