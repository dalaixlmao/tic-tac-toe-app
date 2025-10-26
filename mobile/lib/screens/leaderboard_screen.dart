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
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _currentPage = 1;
  int _currentUserIdRank = 0;

  late TabController _tabController;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _loadLeaderboard();
    _loadStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Handles scroll events for pagination
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      // Load more when user has scrolled 80% of the way
      _loadNextPage();
    }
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
        limit: 10,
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
    if (_pagination == null || !_pagination!.hasNextPage || _isLoadingMore)
      return;

    setState(() {
      _isLoadingMore = true;
      _currentPage++;
    });

    try {
      final result = await _leaderboardService.getLeaderboard(
        page: _currentPage,
        limit: 10,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _entries.addAll(
            List<LeaderboardEntry>.from(result['entries'] as List<dynamic>),
          );
          _pagination = result['pagination'] as LeaderboardPagination;
          _isLoadingMore = false;
        });
      } else {
        setState(() {
          _isLoadingMore = false;
          _currentPage--; // Revert page increment
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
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
      backgroundColor: const Color(0xFFF0F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F9FF),
        foregroundColor: const Color(0xFF03045E),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Leaderboard',
          style: TextStyle(
            color: Color(0xFF03045E),
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0077B6).withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: const Color(0xFF0077B6),
                borderRadius: BorderRadius.circular(12),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: const Color(0xFF023E8A),
              labelStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
              tabs: const [
                Tab(text: 'Rankings'),
                Tab(text: 'Statistics'),
              ],
            ),
          ),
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
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0077B6)),
        ),
      );
    }

    if (_errorMessage != null && _entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF5350).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Color(0xFFEF5350),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Failed to load leaderboard',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFF03045E),
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF023E8A),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () => _loadLeaderboard(),
                icon: const Icon(Icons.refresh, size: 20),
                label: const Text(
                  'Retry',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0077B6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      color: const Color(0xFF0077B6),
      backgroundColor: Colors.white,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // Current user rank banner - Enhanced
          if (_currentUserIdRank > 0)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF0077B6), const Color(0xFF00B4D8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0077B6).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your Current Rank',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '#$_currentUserIdRank',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.trending_up_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Leaderboard entries
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              if (index < _entries.length) {
                final entry = _entries[index];
                return _buildLeaderboardEntry(entry, index + 1);
              }
              return null;
            }, childCount: _entries.length),
          ),

          // Loading more indicator
          if (_isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFF0077B6),
                    ),
                  ),
                ),
              ),
            ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  /// Builds the statistics tab
  Widget _buildStatisticsTab() {
    if (_stats == null) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0077B6)),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overall stats card - Enhanced
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.white, const Color(0xFFF0F9FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0077B6).withValues(alpha: 0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0077B6).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.bar_chart_rounded,
                          color: Color(0xFF0077B6),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Overall Statistics',
                        style: TextStyle(
                          color: Color(0xFF03045E),
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildEnhancedStatRow(
                    'Total Players',
                    '${_stats!.totalUsers}',
                    Icons.people_rounded,
                    const Color(0xFF0077B6),
                  ),
                  const SizedBox(height: 20),
                  Container(height: 1, color: const Color(0xFFE0E0E0)),
                  const SizedBox(height: 20),
                  _buildEnhancedStatRow(
                    'Average Rating',
                    _stats!.averageRatingString,
                    Icons.trending_up_rounded,
                    const Color(0xFF00B4D8),
                  ),
                  const SizedBox(height: 20),
                  Container(height: 1, color: const Color(0xFFE0E0E0)),
                  const SizedBox(height: 20),
                  _buildEnhancedStatRow(
                    'Highest Rating',
                    '${_stats!.highestRating}',
                    Icons.emoji_events_rounded,
                    const Color(0xFFFFD700),
                  ),
                  const SizedBox(height: 20),
                  Container(height: 1, color: const Color(0xFFE0E0E0)),
                  const SizedBox(height: 20),
                  _buildEnhancedStatRow(
                    'Lowest Rating',
                    '${_stats!.lowestRating}',
                    Icons.trending_down_rounded,
                    const Color(0xFFEF5350),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  /// Builds a leaderboard entry widget - Enhanced
  Widget _buildLeaderboardEntry(LeaderboardEntry entry, int displayRank) {
    final isCurrentUser = _authService.currentUser?.uid == entry.id;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // Could navigate to user profile
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: isCurrentUser
                  ? LinearGradient(
                      colors: [
                        const Color(0xFF0077B6).withValues(alpha: 0.15),
                        const Color(0xFF00B4D8).withValues(alpha: 0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: isCurrentUser ? null : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCurrentUser
                    ? const Color(0xFF0077B6)
                    : const Color(0xFFE0E0E0),
                width: isCurrentUser ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: isCurrentUser
                      ? const Color(0xFF0077B6).withValues(alpha: 0.15)
                      : const Color(0xFF0077B6).withValues(alpha: 0.06),
                  blurRadius: isCurrentUser ? 12 : 8,
                  offset: Offset(0, isCurrentUser ? 6 : 3),
                ),
              ],
            ),
            child: Row(
              children: [
                // Rank badge - Enhanced
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _getRankGradient(displayRank),
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: _getRankColor(
                          displayRank,
                        ).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '#$displayRank',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // User info - Enhanced
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.username,
                              style: TextStyle(
                                color: isCurrentUser
                                    ? const Color(0xFF0077B6)
                                    : const Color(0xFF03045E),
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isCurrentUser)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0077B6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.person,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'You',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildInfoChip(
                            Icons.stars_rounded,
                            '${entry.rating}',
                            const Color(0xFF0077B6),
                          ),
                          const SizedBox(width: 8),
                          _buildInfoChip(
                            Icons.games_rounded,
                            entry.recordString,
                            const Color(0xFF00B4D8),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3F2FD),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Win Rate: ${entry.winPercentageString}',
                          style: const TextStyle(
                            color: Color(0xFF0077B6),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Right side info - Enhanced
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF0077B6),
                        const Color(0xFF00B4D8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.trending_up_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${entry.totalGames}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds an info chip
  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: const Color(0xFF023E8A),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds an enhanced statistics row widget
  Widget _buildEnhancedStatRow(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF023E8A),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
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
    if (rank <= 10) return const Color(0xFF0077B6); // Primary blue
    return const Color(0xFF00B4D8); // Secondary blue
  }

  /// Gets the gradient colors for rank display
  List<Color> _getRankGradient(int rank) {
    if (rank == 1) {
      return [const Color(0xFFFFD700), const Color(0xFFFFA000)];
    }
    if (rank == 2) {
      return [const Color(0xFFC0C0C0), const Color(0xFF9E9E9E)];
    }
    if (rank == 3) {
      return [const Color(0xFFCD7F32), const Color(0xFF8D5A00)];
    }
    if (rank <= 10) {
      return [const Color(0xFF0077B6), const Color(0xFF005A8D)];
    }
    return [const Color(0xFF00B4D8), const Color(0xFF0096C7)];
  }
}
