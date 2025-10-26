import 'package:flutter/material.dart';

/// A reusable Tic-Tac-Toe board widget
///
/// Creates a square grid of cells based on the provided [boardSize]
class TicTacToeBoard extends StatelessWidget {
  final int boardSize;
  final List<String> boardState;
  final Function(int)? onCellTap;
  final bool isInteractive;

  const TicTacToeBoard({
    super.key,
    required this.boardSize,
    required this.boardState,
    this.onCellTap,
    this.isInteractive = true,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: boardSize,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: boardSize * boardSize,
          itemBuilder: (context, index) {
            return _buildCell(context, index);
          },
        ),
      ),
    );
  }

  Widget _buildCell(BuildContext context, int index) {
    final cellValue = index < boardState.length ? boardState[index] : '';
    final isEmpty = cellValue.isEmpty;

    return GestureDetector(
      onTap: isInteractive && isEmpty && onCellTap != null
          ? () => onCellTap!(index)
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: isEmpty ? const Color(0xFFF5F5F5) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isEmpty
                ? const Color(0xFFE0E0E0)
                : (cellValue == 'X'
                      ? const Color(0xFF1976D2)
                      : const Color(0xFFE91E63)),
            width: isEmpty ? 1 : 2,
          ),
          boxShadow: isEmpty
              ? null
              : [
                  BoxShadow(
                    color:
                        (cellValue == 'X'
                                ? const Color(0xFF1976D2)
                                : const Color(0xFFE91E63))
                            .withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return ScaleTransition(scale: animation, child: child);
            },
            child: cellValue.isEmpty
                ? const SizedBox.shrink()
                : Text(
                    cellValue,
                    key: ValueKey(cellValue),
                    style: TextStyle(
                      fontSize: _calculateFontSize(context),
                      fontWeight: FontWeight.bold,
                      color: cellValue == 'X'
                          ? const Color(0xFF1976D2)
                          : const Color(0xFFE91E63),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  double _calculateFontSize(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cellSize = (screenWidth - 64) / boardSize;
    return cellSize * 0.5;
  }
}
