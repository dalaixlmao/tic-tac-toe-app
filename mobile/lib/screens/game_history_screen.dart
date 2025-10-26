import 'package:flutter/material.dart';
import '../models/game_history_model.dart';
import '../models/user_model.dart';
import '../services/game_service.dart';
import '../services/user_profile_service.dart';

/// Screen to display user's game history
class GameHistoryScreen extends StatefulWidget {
  const GameHistoryScreen({super.key});

  @override
  State<GameHistoryScreen> createState() => _GameHistoryScreenState();
}

class _GameHistoryScreenState extends State<GameHistoryScreen> {
  final GameService _gameService = GameService();
  final UserProfileService _userProfileService = UserProfileService();

  List<GameHistory> _games = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentRating = 1000;

  @override
  void initState() {
    super.initState();
    _loadGameHistory();
    _testUsernameAPI();
  }

  /// Test the username API with a known user ID
  Future<void> _testUsernameAPI() async {
    debugPrint('🧪 TESTING: Starting username API test...');
    try {
      // Test with one of the user IDs we see in the logs
      final testUserId = 'KvU61JggWrem4g1zHDv49nO3XOJ2';
      debugPrint('🧪 TESTING: Calling getUsernameById for $testUserId');
      final username = await _userProfileService.getUsernameById(testUserId);
      debugPrint('🧪 TESTING: Result for $testUserId: "$username"');
    } catch (e) {
      debugPrint('🧪 TESTING: Error testing username API: $e');
    }
  }

  /// Loads the user's game history and current rating
  Future<void> _loadGameHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load user profile to get current rating
      final profileResult = await _userProfileService.getUserProfile();
      if (profileResult['success'] == true && profileResult['user'] != null) {
        final user = profileResult['user'] as UserModel;
        _currentRating = user.rating;
      }

      // Load game history
      final result = await _gameService.getUserGameHistory(limit: 50);

      if (result['success'] == true) {
        final gamesData = result['games'] as List<Map<String, dynamic>>?;

        if (gamesData != null) {
          // Parse games from API response
          List<GameHistory> games = gamesData
              .map((game) => GameHistory.fromMap(game))
              .toList();

          // Fetch usernames for all players
          debugPrint('🔄 BEFORE username fetch: ${games.length} games loaded');
          debugPrint(
            '🔄 Sample game before username fetch: PlayerX=${games.first.playerX}, PlayerO=${games.first.playerO}',
          );
          debugPrint(
            '🔄 Sample game usernames before: PlayerXUsername=${games.first.playerXUsername}, PlayerOUsername=${games.first.playerOUsername}',
          );

          games = await _fetchUsernamesForGames(games);

          debugPrint(
            '🔄 AFTER username fetch: ${games.length} games processed',
          );
          debugPrint(
            '🔄 Sample game after username fetch: PlayerXUsername=${games.first.playerXUsername}, PlayerOUsername=${games.first.playerOUsername}',
          );

          setState(() {
            _games = games;
            _isLoading = false;
          });

          debugPrint('🔄 STATE UPDATED: ${_games.length} games in state');
        } else {
          setState(() {
            _games = [];
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = result['message'] ?? 'Failed to load game history';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
        _isLoading = false;
      });
    }
  }

  /// Fetches usernames for all players in the game history
  Future<List<GameHistory>> _fetchUsernamesForGames(
    List<GameHistory> games,
  ) async {
    // Collect all unique user IDs
    final Set<String> userIds = {};
    for (final game in games) {
      userIds.add(game.playerX);
      userIds.add(game.playerO);
    }

    debugPrint('🔍 DEBUG: Found ${userIds.length} unique user IDs to fetch');

    // Fetch usernames for all unique user IDs
    final Map<String, String> usernameMap = {};
    for (final userId in userIds) {
      try {
        debugPrint('🔍 DEBUG: Fetching username for userId: $userId');
        final username = await _userProfileService.getUsernameById(userId);
        debugPrint('✅ DEBUG: Got username "$username" for userId: $userId');
        usernameMap[userId] = username;
      } catch (e) {
        debugPrint('❌ DEBUG: Failed to fetch username for $userId: $e');
        // If fetch fails, use truncated userId as fallback
        usernameMap[userId] = userId.length > 8
            ? '${userId.substring(0, 8)}...'
            : userId;
      }
    }

    debugPrint('🔍 DEBUG: Username map: $usernameMap');

    // Update games with fetched usernames
    return games.map((game) {
      final updatedGame = game.copyWithUsernames(
        playerXUsername: usernameMap[game.playerX],
        playerOUsername: usernameMap[game.playerO],
      );
      debugPrint(
        '🔍 DEBUG: Game ${game.id} - PlayerX: ${updatedGame.playerXDisplayName}, PlayerO: ${updatedGame.playerODisplayName}',
      );
      return updatedGame;
    }).toList();
  }

  /// Gets the actual rating change from the game
  String _getRatingChangeText(GameHistory game) {
    final change = game.ratingChange;
    if (change > 0) {
      return '+$change';
    } else if (change < 0) {
      return '$change';
    } else {
      return '±0';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F9FF),
        elevation: 0,
        title: const Text(
          'Game History',
          style: TextStyle(
            color: Color(0xFF03045E),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF03045E)),
            onPressed: _loadGameHistory,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0077B6)),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Color(0xFFE63946)),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Color(0xFF03045E)),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadGameHistory,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0077B6),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_games.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0077B6), Color(0xFF48CAE4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF48CAE4).withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(Icons.history, size: 64, color: Colors.white),
              ),
              const SizedBox(height: 24),
              const Text(
                'No games yet',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF03045E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Start playing to see your history',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.videogame_asset),
                label: const Text('Find a Game'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0077B6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        _buildStatsSummaryCard(),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: _games.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              return _buildGameCard(_games[index], index);
            },
          ),
        ),
      ],
    );
  }

  /// Builds the stats summary card at the top
  Widget _buildStatsSummaryCard() {
    final wins = _games.where((g) => g.isWinner).length;
    final losses = _games.where((g) => g.isLoss).length;
    final winRate = _games.isNotEmpty
        ? (wins / _games.length * 100).toStringAsFixed(1)
        : '0.0';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 12),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Row(
              children: [
                const Text(
                  'Current Rating',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                Text(
                  '$_currentRating',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatBadge(
                  Icons.star_rounded,
                  wins.toString(),
                  'Wins',
                  Colors.white,
                ),
                Container(
                  width: 1,
                  height: 48,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                _buildStatBadge(
                  Icons.close_rounded,
                  losses.toString(),
                  'Losses',
                  Colors.white,
                ),
                Container(
                  width: 1,
                  height: 48,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                _buildStatBadge(
                  Icons.trending_up_rounded,
                  '$winRate%',
                  'Win Rate',
                  Colors.white,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBadge(
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 12),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.9),
            fontSize: 13,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  /// Builds a card for each game in the history
  Widget _buildGameCard(GameHistory game, int index) {
    final formattedDate = _formatDate(game.createdAt);

    Color resultColor;
    IconData resultIcon;

    if (game.isWinner) {
      resultColor = const Color(0xFF10B981); // Emerald green for victory
      resultIcon = Icons.emoji_events;
    } else if (game.isDraw) {
      resultColor = const Color(0xFF6B7280); // Gray for draw
      resultIcon = Icons.handshake;
    } else {
      resultColor = const Color(0xFFEF4444); // Red for defeat
      resultIcon = Icons.close;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header section with status and game ID
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status icon - properly aligned
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: resultColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(resultIcon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status text and rating change in a properly aligned row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            game.isWinner
                                ? 'Victory'
                                : (game.isDraw ? 'Draw' : 'Defeat'),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: resultColor,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: resultColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _getRatingChangeText(game),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: resultColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Game ID badge - properly positioned
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#${_games.length - index}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Player vs Player section - improved alignment
            Row(
              children: [
                Expanded(
                  child: _buildPlayerChip(
                    game.playerXDisplayName,
                    'X',
                    const Color(0xFF3B82F6), // Blue for X
                  ),
                ),
                const SizedBox(width: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'VS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6B7280),
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _buildPlayerChip(
                    game.playerODisplayName,
                    'O',
                    const Color(0xFF10B981), // Green for O
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerChip(String name, String symbol, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                symbol,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  /// Formats a DateTime to a readable string
  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final month = months[date.month - 1];
    final day = date.day.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$month $day, $year • $hour:$minute';
  }
}
