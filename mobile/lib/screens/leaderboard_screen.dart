import 'package:flutter/material.dart';
import '../services/leaderboard_service.dart';
import '../services/auth_service.dart';
import '../models/leaderboard_model.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with TickerProviderStateMixin {
  final LeaderboardService _leaderboardService = LeaderboardService();
  final AuthService _authService = AuthService();

  List<LeaderboardEntry> _entries = [];
  LeaderboardPagination? _pagination;
  LeaderboardStats? _stats;
  bool _isLoading = true;
  String? _errorMessage;
  int _currentPage = 1;
  int _currentUserIdRank = 0;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadLeaderboard();
    _loadStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Loads the leaderboard data
  Future<void> _loadLeaderboard({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _currentPage = 1;
      });
    } else {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await _leaderboardService.getLeaderboard(
        page: _currentPage,
        limit: 20,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _entries = List<LeaderboardEntry>.from(
            result['entries'] as List<dynamic>,
          );
          _pagination = result['pagination'] as LeaderboardPagination;
          _isLoading = false;
          _errorMessage = null;
        });

        // Load current user's rank
        final currentUserId = _authService.currentUser?.uid;
        if (currentUserId != null) {
          _loadUserRank(currentUserId);
        }
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = result['message'] ?? 'Failed to load leaderboard';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'An unexpected error occurred: $e';
      });
    }
  }

  /// Loads leaderboard statistics
  Future<void> _loadStats() async {
    try {
      final result = await _leaderboardService.getLeaderboardStats();

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _stats = result['stats'] as LeaderboardStats;
        });
      }
    } catch (e) {
      debugPrint('Error loading stats: $e');
    }
  }

  /// Loads current user's rank
  Future<void> _loadUserRank(String userId) async {
    try {
      final result = await _leaderboardService.getUserRank(userId);

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _currentUserIdRank = result['rank'] as int;
        });
      }
    } catch (e) {
      debugPrint('Error loading user rank: $e');
    }
  }

  /// Loads next page of leaderboard
  Future<void> _loadNextPage() async {
    if (_pagination == null || !_pagination!.hasNextPage) return;

    setState(() {
      _isLoading = true;
      _currentPage++;
    });

    try {
      final result = await _leaderboardService.getLeaderboard(
        page: _currentPage,
        limit: 20,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _entries.addAll(
            List<LeaderboardEntry>.from(result['entries'] as List<dynamic>),
          );
          _pagination = result['pagination'] as LeaderboardPagination;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _currentPage--; // Revert page increment
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _currentPage--; // Revert page increment
      });
    }
  }

  /// Handles pull-to-refresh
  Future<void> _handleRefresh() async {
    await _loadLeaderboard(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF202124),
      appBar: AppBar(
        backgroundColor: const Color(0xFF202124),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Leaderboard',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF26DFD0),
          indicatorWeight: 3,
          labelColor: const Color(0xFF26DFD0),
          unselectedLabelColor: const Color(0xFFB0B0B0),
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          tabs: const [
            Tab(text: 'Rankings'),
            Tab(text: 'Statistics'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildRankingsTab(), _buildStatisticsTab()],
      ),
    );
  }

  /// Builds the rankings tab
  Widget _buildRankingsTab() {
    if (_isLoading && _entries.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF26DFD0)),
        ),
      );
    }

    if (_errorMessage != null && _entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Color(0xFFEF5350)),
            const SizedBox(height: 16),
            Text(
              'Failed to load leaderboard',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: const Color(0xFFB0B0B0)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _loadLeaderboard(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF26DFD0),
                foregroundColor: Colors.black,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      color: const Color(0xFF26DFD0),
      backgroundColor: const Color(0xFF2D2D30),
      child: CustomScrollView(
        slivers: [
          // Current user rank banner
          if (_currentUserIdRank > 0)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2D30),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF26DFD0), width: 2),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Color(0xFF26DFD0),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your Rank',
                            style: TextStyle(
                              color: Color(0xFFB0B0B0),
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '#$_currentUserIdRank',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.trending_up,
                      color: Color(0xFF26DFD0),
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),

          // Leaderboard entries
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index < _entries.length) {
                  final entry = _entries[index];
                  return _buildLeaderboardEntry(entry, index + 1);
                } else if (_pagination?.hasNextPage == true) {
                  // Load more indicator
                  _loadNextPage();
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF26DFD0),
                        ),
                      ),
                    ),
                  );
                }
                return null;
              },
              childCount:
                  _entries.length + (_pagination?.hasNextPage == true ? 1 : 0),
            ),
          ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
    );
  }

  /// Builds the statistics tab
  Widget _buildStatisticsTab() {
    if (_stats == null) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF26DFD0)),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overall stats card
          Card(
            color: const Color(0xFF2D2D30),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF3D3D40), width: 1),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Overall Statistics',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildStatRow(
                    'Total Players',
                    '${_stats!.totalUsers}',
                    Icons.people,
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    'Average Rating',
                    _stats!.averageRatingString,
                    Icons.trending_up,
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    'Highest Rating',
                    '${_stats!.highestRating}',
                    Icons.emoji_events,
                    color: const Color(0xFFFFD700),
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    'Lowest Rating',
                    '${_stats!.lowestRating}',
                    Icons.trending_down,
                    color: const Color(0xFFEF5350),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Rating distribution info
          Card(
            color: const Color(0xFF2D3D30),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF3D3D40), width: 1),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rating System',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '• Win: +25 points\n'
                    '• Draw: +5 points\n'
                    '• Loss: -15 points\n'
                    '• Starting rating: 1000',
                    style: TextStyle(
                      color: Color(0xFFB0B0B0),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a leaderboard entry widget
  Widget _buildLeaderboardEntry(LeaderboardEntry entry, int displayRank) {
    final isCurrentUser = _authService.currentUser?.uid == entry.id;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? const Color(0xFF26DFD0).withValues(alpha: 0.1)
            : const Color(0xFF2D2D30),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrentUser
              ? const Color(0xFF26DFD0)
              : const Color(0xFF3D3D40),
          width: isCurrentUser ? 2 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _getRankColor(displayRank),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              '#$displayRank',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                entry.username,
                style: TextStyle(
                  color: isCurrentUser ? const Color(0xFF26DFD0) : Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isCurrentUser)
              const Icon(Icons.person, color: Color(0xFF26DFD0), size: 16),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'Rating: ${entry.rating}',
                  style: const TextStyle(
                    color: Color(0xFFB0B0B0),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  entry.recordString,
                  style: const TextStyle(
                    color: Color(0xFFB0B0B0),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Win Rate: ${entry.winPercentageString}',
              style: const TextStyle(color: Color(0xFF808080), fontSize: 12),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.trending_up, color: Color(0xFF26DFD0), size: 20),
            Text(
              '${entry.totalGames}',
              style: const TextStyle(color: Color(0xFFB0B0B0), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds a statistics row widget
  Widget _buildStatRow(
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Row(
      children: [
        Icon(icon, color: color ?? const Color(0xFF26DFD0), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFFB0B0B0), fontSize: 14),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color ?? Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  /// Gets the color for rank display
  Color _getRankColor(int rank) {
    if (rank == 1) return const Color(0xFFFFD700); // Gold
    if (rank == 2) return const Color(0xFFC0C0C0); // Silver
    if (rank == 3) return const Color(0xFFCD7F32); // Bronze
    if (rank <= 10) return const Color(0xFF26DFD0); // Teal for top 10
    return const Color(0xFF666666); // Gray for others
  }
}
