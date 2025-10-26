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
      appBar: AppBar(
        title: const Text('Game History'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading game history...'),
          ],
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
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadGameHistory,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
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
              const Icon(Icons.history, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'No games played yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Start playing to see your game history here!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.videogame_asset),
                label: const Text('Find a Game'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Stats Summary Card
        _buildStatsSummaryCard(),
        const SizedBox(height: 8),

        // Games List
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _games.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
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
    final draws = _games.where((g) => g.isDraw).length;
    final winRate = _games.isNotEmpty
        ? (wins / _games.length * 100).toStringAsFixed(1)
        : '0.0';

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Current Rating',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '$_currentRating',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Wins', wins, Colors.green[300]!),
              _buildStatItem('Losses', losses, Colors.red[300]!),
              _buildStatItem('Draws', draws, Colors.grey[300]!),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Win Rate: $winRate%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            color: color,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  /// Builds a card for each game in the history
  Widget _buildGameCard(GameHistory game, int index) {
    final formattedDate = _formatDate(game.createdAt);

    Color resultColor;
    IconData resultIcon;
    Color cardColor;

    if (game.isWinner) {
      resultColor = Colors.green;
      resultIcon = Icons.emoji_events;
      cardColor = Colors.green.withValues(alpha: 0.1);
    } else if (game.isDraw) {
      resultColor = Colors.grey;
      resultIcon = Icons.handshake;
      cardColor = Colors.grey.withValues(alpha: 0.1);
    } else {
      resultColor = Colors.red;
      resultIcon = Icons.close_rounded;
      cardColor = Colors.red.withValues(alpha: 0.1);
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: resultColor.withValues(alpha: 0.3), width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [cardColor, Colors.transparent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Result Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: resultColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(resultIcon, color: resultColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          game.resultText,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: resultColor,
                          ),
                        ),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '#${_games.length - index}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Rating Change
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: resultColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: resultColor.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      game.ratingChange > 0
                          ? Icons.trending_up
                          : game.ratingChange < 0
                          ? Icons.trending_down
                          : Icons.trending_flat,
                      size: 16,
                      color: resultColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Rating: ${_getRatingChangeText(game)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: resultColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Game Details
              Builder(
                builder: (context) {
                  debugPrint(
                    '🎨 UI RENDER: Game ${game.id} - PlayerX: "${game.playerXDisplayName}", PlayerO: "${game.playerODisplayName}"',
                  );
                  debugPrint(
                    '🎨 UI RENDER: PlayerXUsername: "${game.playerXUsername}", PlayerOUsername: "${game.playerOUsername}"',
                  );
                  debugPrint(
                    '🎨 UI RENDER: PlayerX ID: "${game.playerX}", PlayerO ID: "${game.playerO}"',
                  );

                  return Row(
                    children: [
                      Expanded(
                        child: _buildPlayerInfo(
                          'Player X',
                          game.playerXDisplayName,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'vs',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        child: _buildPlayerInfo(
                          'Player O',
                          game.playerODisplayName,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),

              // Game ID
              Row(
                children: [
                  Icon(Icons.tag, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Game ID: ${game.id}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerInfo(String label, String playerDisplayName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          playerDisplayName,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          overflow: TextOverflow.ellipsis,
        ),
      ],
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
