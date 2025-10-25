import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/tic_tac_toe_board.dart';
import '../services/game_service.dart';

/// Game screen for playing Tic-Tac-Toe
///
/// Displays the game board and game information
class GameScreen extends StatefulWidget {
  final String? gameId;
  final String? opponentUsername;
  final String? playerSymbol;

  const GameScreen({
    super.key,
    this.gameId,
    this.opponentUsername,
    this.playerSymbol,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final GameService _gameService = GameService();
  final int _boardSize = 3;

  // Game state
  late List<String> _boardState;
  String _currentTurn = 'X';
  String _gameStatus = 'IN_PROGRESS';
  String? _winner;
  String? _playerXId;
  String? _playerOId;
  String _opponentUsername = 'Opponent';
  String? _myActualSymbol; // Determined from game state, not matchmaking

  // Real-time listener
  StreamSubscription<Map<String, dynamic>?>? _gameListener;

  // Loading states
  bool _isLoading = true;
  bool _isMakingMove = false;

  @override
  void initState() {
    super.initState();
    _initializeBoard();
    _loadGameData();
  }

  @override
  void dispose() {
    _gameListener?.cancel();
    if (widget.gameId != null) {
      _gameService.stopListeningToGame(widget.gameId!);
    }
    super.dispose();
  }

  void _initializeBoard() {
    _boardState = List.filled(_boardSize * _boardSize, '');
  }

  /// Loads initial game data and starts real-time listener
  Future<void> _loadGameData() async {
    if (widget.gameId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // Get initial game state
      final result = await _gameService.getGame(widget.gameId!);

      if (result['success'] == true) {
        final game = result['game'] as Map<String, dynamic>;
        _updateGameState(game);

        // Start listening for real-time updates
        _startGameListener();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to load game'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading game: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Starts listening for real-time game updates
  void _startGameListener() {
    if (widget.gameId == null) return;

    _gameListener?.cancel();

    _gameListener = _gameService
        .listenToGame(widget.gameId!)
        .listen(
          (gameData) {
            if (gameData != null && mounted) {
              _updateGameState(gameData);
            }
          },
          onError: (error) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Game update error: $error'),
                backgroundColor: Colors.red,
              ),
            );
          },
        );
  }

  /// Updates the game state from server data
  void _updateGameState(Map<String, dynamic> gameData) {
    setState(() {
      _boardState = List<String>.from(gameData['boardState'] ?? []);
      _currentTurn = gameData['currentTurn'] ?? 'X';
      _gameStatus = gameData['status'] ?? 'IN_PROGRESS';
      _winner = gameData['winner'];
      _playerXId = gameData['playerX'];
      _playerOId = gameData['playerO'];

      // Determine actual symbol from game state
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId != null) {
        if (_playerXId == currentUserId) {
          _myActualSymbol = 'X';
        } else if (_playerOId == currentUserId) {
          _myActualSymbol = 'O';
        }
      }

      // Update opponent username if available
      if (widget.opponentUsername != null) {
        _opponentUsername = widget.opponentUsername!;
      }
    });

    // Debug logging
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    print('=== Game State Updated ===');
    print('Current User ID: $currentUserId');
    print('Player X ID: $_playerXId');
    print('Player O ID: $_playerOId');
    print('Current Turn: $_currentTurn');
    print('My Symbol (from matchmaking): ${widget.playerSymbol}');
    print('My ACTUAL Symbol (from game): $_myActualSymbol');
    print('Is My Turn: ${_isMyTurn()}');
    print('Board State: $_boardState');
    print('========================');

    // Show game over dialog if game finished
    if (_gameStatus == 'FINISHED' && mounted) {
      _showGameOverDialog();
    }
  }

  /// Handles cell tap - makes a move via API
  Future<void> _handleCellTap(int index) async {
    print('=== Cell Tap: $index ===');
    print('Is Making Move: $_isMakingMove');
    print('Cell Empty: ${_boardState[index].isEmpty}');
    print('Game Status: $_gameStatus');
    print('Game ID: ${widget.gameId}');
    print('Is My Turn: ${_isMyTurn()}');

    // Validate move
    if (_isMakingMove) return;
    if (_boardState[index].isNotEmpty) return;
    if (_gameStatus != 'IN_PROGRESS') return;
    if (widget.gameId == null) return;

    // Check if it's the player's turn
    if (!_isMyTurn()) {
      print('Turn check failed!');
      print('Current Turn: $_currentTurn');
      print('Player X ID: $_playerXId');
      print('Player O ID: $_playerOId');
      print('Current User ID: ${FirebaseAuth.instance.currentUser?.uid}');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not your turn!'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isMakingMove = true);

    try {
      print('Making move at position $index...');
      final result = await _gameService.makeMove(
        gameId: widget.gameId!,
        position: index,
      );

      print('Move result: ${result['success']}');
      if (result['game'] != null) {
        print('Updated game state received: ${result['game']}');
      }

      if (!mounted) return;

      if (result['success'] == true) {
        print('Move successful! Waiting for real-time update...');
        // Game state will be updated via real-time listener
        // No need to manually update here
      } else {
        print('Move failed: ${result['message']}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to make move'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Exception making move: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error making move: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isMakingMove = false);
      }
    }
  }

  /// Checks if it's the current player's turn
  bool _isMyTurn() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return false;

    if (_currentTurn == 'X') {
      return _playerXId == currentUserId;
    } else {
      return _playerOId == currentUserId;
    }
  }

  /// Shows game over dialog
  void _showGameOverDialog() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isWinner = _winner == currentUserId;
    final isDraw = _winner == null;

    // Delay to ensure dialog shows after build
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(
            isDraw ? 'Draw!' : (isWinner ? 'You Won! 🎉' : 'You Lost'),
            style: TextStyle(
              color: isDraw
                  ? Colors.grey
                  : (isWinner ? Colors.green : Colors.red),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDraw
                    ? Icons.handshake
                    : (isWinner ? Icons.emoji_events : Icons.close),
                size: 64,
                color: isDraw
                    ? Colors.grey
                    : (isWinner ? Colors.green : Colors.red),
              ),
              const SizedBox(height: 16),
              Text(
                isDraw
                    ? 'The game ended in a draw'
                    : (isWinner
                          ? 'Congratulations! You won the game!'
                          : 'Better luck next time!'),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Return to home screen
              },
              child: const Text('Back to Home'),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tic-Tac-Toe'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showGameInfo,
            tooltip: 'Game Info',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading game...'),
                ],
              ),
            )
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Game Info Card
                    _buildGameInfoCard(),
                    const SizedBox(height: 24),

                    // Turn Indicator
                    _buildTurnIndicator(),
                    const SizedBox(height: 24),

                    // Game Board
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 500,
                            maxHeight: 500,
                          ),
                          child: Stack(
                            children: [
                              TicTacToeBoard(
                                boardSize: _boardSize,
                                boardState: _boardState,
                                onCellTap: _handleCellTap,
                                isInteractive:
                                    _gameStatus == 'IN_PROGRESS' &&
                                    !_isMakingMove,
                              ),
                              if (_isMakingMove)
                                Container(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action Buttons
                    if (_gameStatus == 'IN_PROGRESS') _buildActionButtons(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildGameInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D30),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3D3D40), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Opponent',
                style: TextStyle(fontSize: 12, color: Color(0xFFB0B0B0)),
              ),
              const SizedBox(height: 4),
              Text(
                _opponentUsername,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ],
          ),
          Container(width: 1, height: 40, color: const Color(0xFF3D3D40)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'You are',
                style: TextStyle(fontSize: 12, color: Color(0xFFB0B0B0)),
              ),
              const SizedBox(height: 4),
              Text(
                _myActualSymbol ?? widget.playerSymbol ?? 'X',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: (_myActualSymbol ?? widget.playerSymbol) == 'X'
                      ? const Color(0xFF26DFD0)
                      : const Color(0xFFEF5350),
                ),
              ),
            ],
          ),
          Container(width: 1, height: 40, color: const Color(0xFF3D3D40)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Game ID',
                style: TextStyle(fontSize: 12, color: Color(0xFFB0B0B0)),
              ),
              const SizedBox(height: 4),
              Text(
                widget.gameId?.substring(0, 8) ?? 'N/A',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTurnIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: _currentTurn == 'X'
            ? const Color(0xFF26DFD0).withValues(alpha: 0.1)
            : const Color(0xFFEF5350).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _currentTurn == 'X'
              ? const Color(0xFF26DFD0)
              : const Color(0xFFEF5350),
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Current Turn: ',
            style: TextStyle(fontSize: 16, color: Colors.grey[400]),
          ),
          Text(
            _currentTurn,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _currentTurn == 'X'
                  ? const Color(0xFF26DFD0)
                  : const Color(0xFFEF5350),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _handleForfeit,
        icon: const Icon(Icons.flag),
        label: const Text('Forfeit Game'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFEF5350),
          side: const BorderSide(color: Color(0xFFEF5350), width: 2),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> _handleForfeit() async {
    if (widget.gameId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forfeit Game'),
        content: const Text(
          'Are you sure you want to forfeit? Your opponent will win.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Forfeit',
              style: TextStyle(color: Color(0xFFEF5350)),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final result = await _gameService.forfeitGame(widget.gameId!);

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Game forfeited'),
            backgroundColor: Colors.orange,
          ),
        );

        // Game state will be updated via real-time listener
        // which will show the game over dialog
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to forfeit game'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error forfeiting game: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showGameInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Game Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('Game ID', widget.gameId ?? 'N/A'),
            const SizedBox(height: 8),
            _buildInfoRow('Opponent', _opponentUsername),
            const SizedBox(height: 8),
            _buildInfoRow(
              'Your Symbol',
              _myActualSymbol ?? widget.playerSymbol ?? 'X',
            ),
            const SizedBox(height: 8),
            _buildInfoRow('Current Turn', _currentTurn),
            const SizedBox(height: 8),
            _buildInfoRow('Status', _gameStatus),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '$label:',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFFB0B0B0),
          ),
        ),
        Text(value, style: const TextStyle(color: Color(0xFFFFFFFF))),
      ],
    );
  }
}
