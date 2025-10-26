import 'package:flutter/material.dart';
import 'dart:async';
import '../services/auth_service.dart';
import '../services/matchmaking_service.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final MatchmakingService _matchmakingService = MatchmakingService();

  bool _isSearchingForMatch = false;
  StreamSubscription<Map<String, dynamic>?>? _matchListener;
  String? _queueStatus;
  int? _queuePosition;
  int? _queueSize;
  int? _estimatedWaitSeconds;

  @override
  void dispose() {
    _matchListener?.cancel();
    super.dispose();
  }

  /// Handles joining the matchmaking queue
  Future<void> _handleFindGame() async {
    if (_isSearchingForMatch) {
      // Already searching, cancel the search
      await _cancelMatchmaking();
      return;
    }

    setState(() {
      _isSearchingForMatch = true;
      _queueStatus = 'Joining queue...';
    });

    try {
      final result = await _matchmakingService.joinMatchmakingQueue();

      if (!mounted) return;

      if (result['success'] == true) {
        final status = result['status'];

        if (status == 'searching') {
          setState(() {
            _queueStatus = 'Searching for opponent...';
            _queuePosition = result['queuePosition'];
            _queueSize = result['queueSize'];
            _estimatedWaitSeconds = result['estimatedWaitSeconds'];
          });

          // Start listening for match results
          final userId = _authService.currentUser?.uid;
          if (userId != null) {
            _startMatchListener(userId);
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Searching for match... Position: $_queuePosition/$_queueSize',
              ),
              backgroundColor: Colors.blue,
              duration: const Duration(seconds: 3),
            ),
          );
        } else if (status == 'already_in_game') {
          setState(() {
            _isSearchingForMatch = false;
            _queueStatus = null;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Already in game: ${result['gameId']}'),
              backgroundColor: Colors.orange,
            ),
          );

          // Navigate to game screen
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => GameScreen(
                gameId: result['gameId'],
                opponentUsername: 'Opponent',
                playerSymbol: 'X',
              ),
            ),
          );
        } else if (status == 'already_in_queue') {
          setState(() {
            _queueStatus = 'Already in queue';
          });

          // Continue listening for match
          final userId = _authService.currentUser?.uid;
          if (userId != null) {
            _startMatchListener(userId);
          }
        }
      } else {
        setState(() {
          _isSearchingForMatch = false;
          _queueStatus = null;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to join queue'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isSearchingForMatch = false;
        _queueStatus = null;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  /// Starts listening for match results
  void _startMatchListener(String userId) {
    _matchListener?.cancel();

    _matchListener = _matchmakingService
        .listenForMatchResult(userId)
        .listen(
          (matchData) {
            if (matchData == null) return;

            final status = matchData['status'];

            if (status == 'matched') {
              _handleMatchFound(matchData);
            } else if (status == 'searching') {
              setState(() {
                _queueStatus = 'Still searching...';
              });
            }
          },
          onError: (error) {
            if (!mounted) return;

            setState(() {
              _isSearchingForMatch = false;
              _queueStatus = null;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Match listener error: $error'),
                backgroundColor: Colors.red,
              ),
            );
          },
        );
  }

  /// Handles when a match is found
  void _handleMatchFound(Map<String, dynamic> matchData) {
    _matchListener?.cancel();

    setState(() {
      _isSearchingForMatch = false;
      _queueStatus = null;
      _queuePosition = null;
      _queueSize = null;
      _estimatedWaitSeconds = null;
    });

    if (!mounted) return;

    final gameId = matchData['gameId'];
    final opponentUsername = matchData['opponentUsername'];
    final symbol = matchData['symbol'];

    // Show match found dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Match Found!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Opponent: $opponentUsername'),
            const SizedBox(height: 8),
            Text('You are playing as: $symbol'),
            const SizedBox(height: 8),
            Text('Game ID: $gameId'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to game screen
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => GameScreen(
                    gameId: gameId,
                    opponentUsername: opponentUsername,
                    playerSymbol: symbol,
                  ),
                ),
              );
            },
            child: const Text('Start Game'),
          ),
        ],
      ),
    );
  }

  /// Cancels matchmaking
  Future<void> _cancelMatchmaking() async {
    try {
      final result = await _matchmakingService.leaveMatchmakingQueue();

      _matchListener?.cancel();

      setState(() {
        _isSearchingForMatch = false;
        _queueStatus = null;
        _queuePosition = null;
        _queueSize = null;
        _estimatedWaitSeconds = null;
      });

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Left queue'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to leave queue'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.pushNamed(context, '/profile');
            },
            tooltip: 'Profile',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Home Icon
                const Icon(Icons.home, size: 100, color: Colors.blue),
                const SizedBox(height: 24),

                // Welcome Text
                Text(
                  'Home Screen',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  'Ready to play tic tac toe?',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                // Queue Status Display
                if (_isSearchingForMatch && _queueStatus != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue, width: 2),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _queueStatus!,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                        if (_queuePosition != null && _queueSize != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Position: $_queuePosition / $_queueSize',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                        if (_estimatedWaitSeconds != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Estimated wait: $_estimatedWaitSeconds seconds',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Find a Game Button (Primary Action)
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: _handleFindGame,
                    icon: Icon(
                      _isSearchingForMatch
                          ? Icons.close
                          : Icons.videogame_asset,
                      size: 28,
                    ),
                    label: Text(
                      _isSearchingForMatch ? 'Cancel Search' : 'Find a Game',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isSearchingForMatch
                          ? Colors.red
                          : Colors.blue,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Game History Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/game-history');
                    },
                    icon: const Icon(Icons.history),
                    label: const Text('Game History'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.purple,
                      side: const BorderSide(color: Colors.purple, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Leaderboard Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/leaderboard');
                    },
                    icon: const Icon(Icons.leaderboard),
                    label: const Text('Leaderboard'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                      side: const BorderSide(color: Colors.orange, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Profile Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/profile');
                    },
                    icon: const Icon(Icons.person),
                    label: const Text('View Profile'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(color: Colors.blue, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Logout Button
                if (_authService.currentUser != null)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Logout'),
                            content: const Text(
                              'Are you sure you want to logout?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Logout'),
                              ),
                            ],
                          ),
                        );

                        if (confirmed == true) {
                          await _authService.logout();
                          if (mounted) {
                            if (!context.mounted) return;
                            Navigator.pushReplacementNamed(context, '/welcome');
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Logged out successfully'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
