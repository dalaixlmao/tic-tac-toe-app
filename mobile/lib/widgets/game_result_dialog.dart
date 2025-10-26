import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Enhanced game result dialog with smooth animations and micro-interactions
class GameResultDialog extends StatefulWidget {
  final bool isWinner;
  final bool isDraw;
  final VoidCallback onBackToHome;

  const GameResultDialog({
    super.key,
    required this.isWinner,
    required this.isDraw,
    required this.onBackToHome,
  });

  @override
  State<GameResultDialog> createState() => _GameResultDialogState();
}

class _GameResultDialogState extends State<GameResultDialog>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _particleController;
  late AnimationController _buttonController;
  late AnimationController _confettiController;

  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _particleAnimation;
  late Animation<double> _buttonScaleAnimation;
  late Animation<double> _confettiAnimation;

  @override
  void initState() {
    super.initState();

    // Main animation controller
    _mainController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Particle animation controller
    _particleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // Button animation controller
    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // Confetti animation controller (only for winner)
    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    // Main animations
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.3, 0.9, curve: Curves.easeOut),
      ),
    );

    _rotationAnimation = Tween<double>(begin: -0.1, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.7, curve: Curves.elasticOut),
      ),
    );

    // Particle animation
    _particleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _particleController, curve: Curves.easeOut),
    );

    // Button animation
    _buttonScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _buttonController, curve: Curves.elasticOut),
    );

    // Confetti animation
    _confettiAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _confettiController, curve: Curves.easeOut),
    );

    // Start animations
    _mainController.forward();
    _particleController.forward();

    // Start confetti for winner
    if (widget.isWinner) {
      _confettiController.forward();
    }

    // Delay button animation
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        _buttonController.forward();
      }
    });
  }

  @override
  void dispose() {
    _mainController.dispose();
    _particleController.dispose();
    _buttonController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: AnimatedBuilder(
        animation: _mainController,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.rotate(
              angle: _rotationAnimation.value,
              child: Opacity(
                opacity: _fadeAnimation.value,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: _getShadowColor().withValues(alpha: 0.3),
                        blurRadius: 40,
                        offset: const Offset(0, 20),
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: _getShadowColor().withValues(alpha: 0.1),
                        blurRadius: 80,
                        offset: const Offset(0, 40),
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Confetti effects for winner (background overlay)
                      if (widget.isWinner) _buildConfettiEffects(),

                      // Particle effects background (overlay)
                      _buildParticleEffects(),

                      // Main content
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Main icon with animation
                          _buildMainIcon(),

                          const SizedBox(height: 16),

                          // Title with slide animation
                          Transform.translate(
                            offset: Offset(0, _slideAnimation.value),
                            child: _buildTitle(),
                          ),

                          const SizedBox(height: 8),

                          // Subtitle with slide animation
                          Transform.translate(
                            offset: Offset(0, _slideAnimation.value),
                            child: _buildSubtitle(),
                          ),

                          const SizedBox(height: 24),

                          // Action button with delayed animation
                          AnimatedBuilder(
                            animation: _buttonController,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: _buttonScaleAnimation.value,
                                child: _buildActionButton(),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConfettiEffects() {
    return AnimatedBuilder(
      animation: _confettiAnimation,
      builder: (context, child) {
        return Positioned.fill(
          child: Stack(
            children: List.generate(20, (index) {
              final random = math.Random(index);
              final colors = [
                const Color(0xFF4CAF50),
                const Color(0xFF2196F3),
                const Color(0xFFFF9800),
                const Color(0xFFE91E63),
                const Color(0xFF9C27B0),
              ];

              // Start from top of dialog and fall down
              final startX = random.nextDouble() * 300;
              final startY =
                  -20 - random.nextDouble() * 20; // Start above dialog
              final endX = startX + (random.nextDouble() - 0.5) * 100;
              final endY = 400 + random.nextDouble() * 100; // Fall below dialog

              return ConfettiParticle(
                color: colors[random.nextInt(colors.length)],
                size: 3 + random.nextDouble() * 4,
                duration: Duration(milliseconds: 2000 + random.nextInt(1000)),
                startPosition: Offset(startX, startY),
                endPosition: Offset(endX, endY),
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildParticleEffects() {
    if (widget.isDraw) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _particleAnimation,
      builder: (context, child) {
        return Positioned.fill(
          child: Center(
            child: SizedBox(
              width: 120,
              height: 120,
              child: Stack(
                children: List.generate(6, (index) {
                  final angle = (index * 60) * (math.pi / 180);
                  final radius = 30 + (_particleAnimation.value * 15);
                  final x = math.cos(angle) * radius;
                  final y = math.sin(angle) * radius;

                  return Positioned(
                    left: 60 + x - 3,
                    top: 60 + y - 3,
                    child: Opacity(
                      opacity: (1 - _particleAnimation.value).clamp(0.0, 1.0),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.isWinner
                              ? const Color(0xFF4CAF50)
                              : const Color(0xFFE63946),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (widget.isWinner
                                          ? const Color(0xFF4CAF50)
                                          : const Color(0xFFE63946))
                                      .withValues(alpha: 0.6),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainIcon() {
    return AnimatedBuilder(
      animation: _mainController,
      builder: (context, child) {
        return Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: _getIconColors(),
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _getIconColors().last.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Icon(_getIcon(), color: Colors.white, size: 40),
        );
      },
    );
  }

  Widget _buildTitle() {
    return Text(
      _getTitle(),
      style: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: _getTitleColor(),
        letterSpacing: -0.5,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildSubtitle() {
    return Text(
      _getSubtitle(),
      style: const TextStyle(
        fontSize: 16,
        color: Color(0xFF023E8A),
        letterSpacing: 0.25,
        height: 1.4,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: () {
          // Add haptic feedback
          _buttonController.reverse().then((_) {
            widget.onBackToHome();
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0077B6),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          shadowColor: const Color(0xFF0077B6).withValues(alpha: 0.3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.home, size: 18),
            const SizedBox(width: 8),
            const Text(
              'Back to Home',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods
  IconData _getIcon() {
    if (widget.isDraw) {
      return Icons.handshake_rounded;
    } else if (widget.isWinner) {
      return Icons.emoji_events_rounded;
    } else {
      return Icons.close_rounded;
    }
  }

  String _getTitle() {
    if (widget.isDraw) {
      return 'Draw!';
    } else if (widget.isWinner) {
      return 'You Won!';
    } else {
      return 'You Lost';
    }
  }

  String _getSubtitle() {
    if (widget.isDraw) {
      return 'The game ended in a draw.\nGreat game!';
    } else if (widget.isWinner) {
      return 'Congratulations! You won the game!\nWell played!';
    } else {
      return 'Better luck next time!\nKeep practicing!';
    }
  }

  Color _getTitleColor() {
    if (widget.isDraw) {
      return const Color(0xFF6B7280);
    } else if (widget.isWinner) {
      return const Color(0xFF4CAF50);
    } else {
      return const Color(0xFFE63946);
    }
  }

  List<Color> _getIconColors() {
    if (widget.isDraw) {
      return [const Color(0xFF9CA3AF), const Color(0xFF6B7280)];
    } else if (widget.isWinner) {
      return [const Color(0xFF4CAF50), const Color(0xFF2E7D32)];
    } else {
      return [const Color(0xFFE63946), const Color(0xFFB71C1C)];
    }
  }

  Color _getShadowColor() {
    if (widget.isDraw) {
      return const Color(0xFF6B7280);
    } else if (widget.isWinner) {
      return const Color(0xFF4CAF50);
    } else {
      return const Color(0xFFE63946);
    }
  }
}

/// Confetti particle effect for celebration
class ConfettiParticle extends StatefulWidget {
  final Color color;
  final double size;
  final Duration duration;
  final Offset startPosition;
  final Offset endPosition;

  const ConfettiParticle({
    super.key,
    required this.color,
    required this.size,
    required this.duration,
    required this.startPosition,
    required this.endPosition,
  });

  @override
  State<ConfettiParticle> createState() => _ConfettiParticleState();
}

class _ConfettiParticleState extends State<ConfettiParticle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this);

    _animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.linear));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _animation.value;
        final currentPosition = Offset.lerp(
          widget.startPosition,
          widget.endPosition,
          progress,
        )!;

        return Positioned(
          left: currentPosition.dx - widget.size / 2,
          top: currentPosition.dy - widget.size / 2,
          child: Transform.rotate(
            angle: _rotationAnimation.value,
            child: Opacity(
              opacity: (1 - progress).clamp(0.0, 1.0),
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.6),
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
