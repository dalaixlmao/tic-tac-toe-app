import 'package:flutter/material.dart';
import 'dart:async';
import '../services/auth_service.dart';
import '../services/matchmaking_service.dart';
import 'game_screen.dart';

/// Dedicated screen for finding and managing matchmaking
class MatchmakingScreen extends StatefulWidget {
  const MatchmakingScreen({super.key});

  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen>
    with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final MatchmakingService _matchmakingService = MatchmakingService();

  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _fadeAnimation;

  bool _isSearchingForMatch = false;
  StreamSubscription<Map<String, dynamic>?>? _matchListener;
  String? _queueStatus;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // Auto-start matchmaking when screen opens
    _handleFindGame();
  }

  @override
  void dispose() {
    _matchListener?.cancel();
    _timeoutTimer?.cancel();
    _animationController.dispose();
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
          });

          // Start listening for match results
          final userId = _authService.currentUser?.uid;
          if (userId != null) {
            _startMatchListener(userId);
            _startTimeoutTimer();
          }

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Searching for match...'),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 3),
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
          Navigator.pushReplacement(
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
    _timeoutTimer?.cancel();

    setState(() {
      _isSearchingForMatch = false;
      _queueStatus = null;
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF48CAE4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Match Found!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You have been matched with an opponent!',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            _buildMatchInfoRow('Opponent', opponentUsername),
            const SizedBox(height: 12),
            _buildMatchInfoRow('You are playing as', symbol),
            const SizedBox(height: 12),
            _buildMatchInfoRow('Game ID', gameId),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to game screen
              Navigator.pushReplacement(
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
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0077B6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Start Game'),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchInfoRow(String label, String value) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF023E8A),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF03045E),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  /// Starts the 3-minute timeout timer
  void _startTimeoutTimer() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(minutes: 3), () {
      if (mounted && _isSearchingForMatch) {
        _handleTimeout();
      }
    });
  }

  /// Handles timeout when no match is found after 3 minutes
  void _handleTimeout() {
    _matchListener?.cancel();
    _timeoutTimer?.cancel();

    setState(() {
      _isSearchingForMatch = false;
      _queueStatus = null;
    });

    if (!mounted) return;

    // Show timeout message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No match found. Returning to home screen.'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );

    // Cancel matchmaking and return to home
    _matchmakingService.leaveMatchmakingQueue().then((_) {
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  /// Cancels matchmaking
  Future<void> _cancelMatchmaking() async {
    try {
      final result = await _matchmakingService.leaveMatchmakingQueue();

      _matchListener?.cancel();
      _timeoutTimer?.cancel();

      setState(() {
        _isSearchingForMatch = false;
        _queueStatus = null;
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

      // Navigate back to home
      Navigator.pop(context);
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
      backgroundColor: const Color(0xFFF0F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F9FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF03045E)),
          onPressed: () => _cancelMatchmaking(),
          tooltip: 'Cancel',
        ),
        title: const Text(
          'Finding Match',
          style: TextStyle(
            color: Color(0xFF03045E),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated searching icon
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0077B6), Color(0xFF48CAE4)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF48CAE4,
                              ).withValues(alpha: 0.4),
                              blurRadius: 40,
                              offset: const Offset(0, 20),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.search,
                          size: 80,
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 48),

                // Searching text
                AnimatedBuilder(
                  animation: _fadeAnimation,
                  builder: (context, child) {
                    return Opacity(opacity: _fadeAnimation.value, child: child);
                  },
                  child: Column(
                    children: [
                      const Text(
                        'Searching for Opponent',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF03045E),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _queueStatus ?? 'Please wait...',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF023E8A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),

                // Cancel button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _cancelMatchmaking,
                    icon: const Icon(Icons.close, size: 24),
                    label: const Text(
                      'Cancel Search',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE63946),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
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
