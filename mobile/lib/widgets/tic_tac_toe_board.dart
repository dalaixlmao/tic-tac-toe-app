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
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D30),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF3D3D40), width: 2),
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
          color: const Color(0xFF202124),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isEmpty
                ? const Color(0xFF3D3D40)
                : (cellValue == 'X'
                      ? const Color(0xFF26DFD0)
                      : const Color(0xFFEF5350)),
            width: 2,
          ),
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: cellValue.isEmpty
                ? const SizedBox.shrink()
                : Text(
                    cellValue,
                    key: ValueKey(cellValue),
                    style: TextStyle(
                      fontSize: _calculateFontSize(context),
                      fontWeight: FontWeight.bold,
                      color: cellValue == 'X'
                          ? const Color(0xFF26DFD0)
                          : const Color(0xFFEF5350),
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

