class UserModel {
  final String id;
  final String email;
  final String username;
  final int rating;
  final int wins;
  final int losses;
  final int draws;
  final String? currentGameId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    required this.email,
    required this.username,
    required this.rating,
    required this.wins,
    required this.losses,
    required this.draws,
    this.currentGameId,
    required this.createdAt,
    required this.updatedAt,
  });

  // Factory constructor to create UserModel from JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String? ?? '', // Handle missing email
      username: json['username'] as String,
      rating: (json['rating'] as num).toInt(),
      wins: (json['wins'] as num).toInt(),
      losses: (json['losses'] as num).toInt(),
      draws: (json['draws'] as num).toInt(),
      currentGameId: json['currentGameId'] as String?,
      createdAt: json['createdAt'] != null
          ? _parseDateTime(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? _parseDateTime(json['updatedAt'])
          : DateTime.now(),
    );
  }

  // Convert UserModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'rating': rating,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'currentGameId': currentGameId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // Helper method to parse DateTime from various formats
  static DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) {
      return value;
    } else if (value is String) {
      return DateTime.parse(value);
    } else if (value is Map && value.containsKey('_seconds')) {
      // Firestore Timestamp format
      return DateTime.fromMillisecondsSinceEpoch(
        (value['_seconds'] as int) * 1000,
      );
    }
    return DateTime.now();
  }

  // Copy with method for immutability
  UserModel copyWith({
    String? id,
    String? email,
    String? username,
    int? rating,
    int? wins,
    int? losses,
    int? draws,
    String? currentGameId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      username: username ?? this.username,
      rating: rating ?? this.rating,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      draws: draws ?? this.draws,
      currentGameId: currentGameId ?? this.currentGameId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Get win rate percentage
  double get winRate {
    final totalGames = wins + losses + draws;
    if (totalGames == 0) return 0.0;
    return (wins / totalGames) * 100;
  }

  // Get total games played
  int get totalGames => wins + losses + draws;

  // Get formatted record string (e.g., "10W - 5L - 2D")
  String get recordString => '${wins}W - ${losses}L - ${draws}D';

  @override
  String toString() {
    return 'UserModel(id: $id, username: $username, email: $email, rating: $rating, record: $recordString)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is UserModel &&
        other.id == id &&
        other.email == email &&
        other.username == username &&
        other.rating == rating &&
        other.wins == wins &&
        other.losses == losses &&
        other.draws == draws &&
        other.currentGameId == currentGameId;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      email,
      username,
      rating,
      wins,
      losses,
      draws,
      currentGameId,
    );
  }
}
