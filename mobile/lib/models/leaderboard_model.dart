class LeaderboardEntry {
  final String id;
  final String username;
  final int rating;
  final int wins;
  final int losses;
  final int draws;
  final int totalGames;
  final double winPercentage;
  final int rank;
  final DateTime lastUpdated;

  const LeaderboardEntry({
    required this.id,
    required this.username,
    required this.rating,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.totalGames,
    required this.winPercentage,
    required this.rank,
    required this.lastUpdated,
  });

  // Factory constructor to create LeaderboardEntry from JSON
  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      id: json['id'] as String,
      username: json['username'] as String,
      rating: (json['rating'] as num).toInt(),
      wins: (json['wins'] as num).toInt(),
      losses: (json['losses'] as num).toInt(),
      draws: (json['draws'] as num).toInt(),
      totalGames: (json['totalGames'] as num).toInt(),
      winPercentage: (json['winPercentage'] as num).toDouble(),
      rank: (json['rank'] as num).toInt(),
      lastUpdated: _parseDateTime(json['lastUpdated']),
    );
  }

  // Convert LeaderboardEntry to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'rating': rating,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'totalGames': totalGames,
      'winPercentage': winPercentage,
      'rank': rank,
      'lastUpdated': lastUpdated.toIso8601String(),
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
  LeaderboardEntry copyWith({
    String? id,
    String? username,
    int? rating,
    int? wins,
    int? losses,
    int? draws,
    int? totalGames,
    double? winPercentage,
    int? rank,
    DateTime? lastUpdated,
  }) {
    return LeaderboardEntry(
      id: id ?? this.id,
      username: username ?? this.username,
      rating: rating ?? this.rating,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      draws: draws ?? this.draws,
      totalGames: totalGames ?? this.totalGames,
      winPercentage: winPercentage ?? this.winPercentage,
      rank: rank ?? this.rank,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  // Get formatted record string (e.g., "10W - 5L - 2D")
  String get recordString => '${wins}W - ${losses}L - ${draws}D';

  // Get formatted win percentage string
  String get winPercentageString => '${winPercentage.toStringAsFixed(1)}%';

  @override
  String toString() {
    return 'LeaderboardEntry(id: $id, username: $username, rating: $rating, rank: $rank, record: $recordString)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is LeaderboardEntry &&
        other.id == id &&
        other.username == username &&
        other.rating == rating &&
        other.wins == wins &&
        other.losses == losses &&
        other.draws == draws &&
        other.totalGames == totalGames &&
        other.winPercentage == winPercentage &&
        other.rank == rank;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      username,
      rating,
      wins,
      losses,
      draws,
      totalGames,
      winPercentage,
      rank,
    );
  }
}

class LeaderboardPagination {
  final int limit;
  final int offset;
  final int total;
  final int currentPage;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  const LeaderboardPagination({
    required this.limit,
    required this.offset,
    required this.total,
    required this.currentPage,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  // Factory constructor to create LeaderboardPagination from JSON
  factory LeaderboardPagination.fromJson(Map<String, dynamic> json) {
    return LeaderboardPagination(
      limit: (json['limit'] as num).toInt(),
      offset: (json['offset'] as num).toInt(),
      total: (json['total'] as num).toInt(),
      currentPage: (json['currentPage'] as num).toInt(),
      totalPages: (json['totalPages'] as num).toInt(),
      hasNextPage: json['hasNextPage'] as bool,
      hasPreviousPage: json['hasPreviousPage'] as bool,
    );
  }

  // Convert LeaderboardPagination to JSON
  Map<String, dynamic> toJson() {
    return {
      'limit': limit,
      'offset': offset,
      'total': total,
      'currentPage': currentPage,
      'totalPages': totalPages,
      'hasNextPage': hasNextPage,
      'hasPreviousPage': hasPreviousPage,
    };
  }

  // Copy with method for immutability
  LeaderboardPagination copyWith({
    int? limit,
    int? offset,
    int? total,
    int? currentPage,
    int? totalPages,
    bool? hasNextPage,
    bool? hasPreviousPage,
  }) {
    return LeaderboardPagination(
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
      total: total ?? this.total,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      hasPreviousPage: hasPreviousPage ?? this.hasPreviousPage,
    );
  }

  @override
  String toString() {
    return 'LeaderboardPagination(currentPage: $currentPage, totalPages: $totalPages, total: $total)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is LeaderboardPagination &&
        other.limit == limit &&
        other.offset == offset &&
        other.total == total &&
        other.currentPage == currentPage &&
        other.totalPages == totalPages &&
        other.hasNextPage == hasNextPage &&
        other.hasPreviousPage == hasPreviousPage;
  }

  @override
  int get hashCode {
    return Object.hash(
      limit,
      offset,
      total,
      currentPage,
      totalPages,
      hasNextPage,
      hasPreviousPage,
    );
  }
}

class LeaderboardStats {
  final int totalUsers;
  final double averageRating;
  final int highestRating;
  final int lowestRating;

  const LeaderboardStats({
    required this.totalUsers,
    required this.averageRating,
    required this.highestRating,
    required this.lowestRating,
  });

  // Factory constructor to create LeaderboardStats from JSON
  factory LeaderboardStats.fromJson(Map<String, dynamic> json) {
    return LeaderboardStats(
      totalUsers: (json['totalUsers'] as num).toInt(),
      averageRating: (json['averageRating'] as num).toDouble(),
      lowestRating: (json['lowestRating'] as num).toInt(),
      highestRating: (json['highestRating'] as num).toInt(),
    );
  }

  // Convert LeaderboardStats to JSON
  Map<String, dynamic> toJson() {
    return {
      'totalUsers': totalUsers,
      'averageRating': averageRating,
      'highestRating': highestRating,
      'lowestRating': lowestRating,
    };
  }

  // Copy with method for immutability
  LeaderboardStats copyWith({
    int? totalUsers,
    double? averageRating,
    int? highestRating,
    int? lowestRating,
  }) {
    return LeaderboardStats(
      totalUsers: totalUsers ?? this.totalUsers,
      averageRating: averageRating ?? this.averageRating,
      highestRating: highestRating ?? this.highestRating,
      lowestRating: lowestRating ?? this.lowestRating,
    );
  }

  // Get formatted average rating string
  String get averageRatingString => averageRating.toStringAsFixed(1);

  @override
  String toString() {
    return 'LeaderboardStats(totalUsers: $totalUsers, averageRating: $averageRatingString, highestRating: $highestRating, lowestRating: $lowestRating)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is LeaderboardStats &&
        other.totalUsers == totalUsers &&
        other.averageRating == averageRating &&
        other.highestRating == highestRating &&
        other.lowestRating == lowestRating;
  }

  @override
  int get hashCode {
    return Object.hash(
      totalUsers,
      averageRating,
      highestRating,
      lowestRating,
    );
  }
}
