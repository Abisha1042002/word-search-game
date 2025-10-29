import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'databasehelper.dart';
import 'package:confetti/confetti.dart';
class GamesScreen extends StatefulWidget {
  final int level;
  final String categoryFile; // JSON file path for this category
  final String category;

  const GamesScreen({
    super.key,
    required this.level,
    required this.categoryFile,
    required this.category,
  });

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  List<List<String>> grid = [];
  List<String> words = [];
  List<String> foundWords = [];
  List<List<bool>> highlight = [];

  List<Color> wordColors = [
    Colors.green,
    Colors.orange,
    Colors.blue,
    Colors.pink,
    Colors.teal,
    Colors.purple,
    Colors.redAccent,
    Colors.indigo,
  ];
  Map<Offset, Color> cellColors = {}; // To store cell → color mapping

  final Set<Offset> selectedCells = {};
  Offset? _startDragCell;
  List<Offset> _finalSelectedLine = [];

  @override
  void initState() {
    super.initState();
    loadLevelData();
  }

  Future<void> loadLevelData() async {
    try {
      final data = await rootBundle.loadString(widget.categoryFile);
      final jsonData = json.decode(data);

      // Find the level from JSON
      final selectedLevel = jsonData['levels']
          .firstWhere((lvl) => lvl['level'] == widget.level, orElse: () => null);

      if (selectedLevel != null) {
        setState(() {
          grid = List<List<String>>.from(
              selectedLevel['grid'].map((row) => List<String>.from(row)));
          words = List<String>.from(selectedLevel['words']);
          highlight = List.generate(
              grid.length, (r) => List.generate(grid[0].length, (c) => false));
        });
      }
    } catch (e) {
      debugPrint("Error loading level: $e");
    }
  }

  // --- NEW: Helper function to get cell index from a position ---
  /// Calculates the row and column index from a local tap/drag position.
  /// Uses clamp() to prevent out-of-bounds errors on the edges.
  Offset _getCellIndexFromPosition(Offset localPos, Size gridSize) {
    final int numRows = grid.length;
    final int numCols = grid[0].length;
    final double cellWidth = gridSize.width / numCols;
    final double cellHeight = gridSize.height / numRows;

    final int col = (localPos.dx / cellWidth).floor().clamp(0, numCols - 1);
    final int row = (localPos.dy / cellHeight).floor().clamp(0, numRows - 1);

    return Offset(row.toDouble(), col.toDouble());
  }

  // --- NEW: Bresenham's Line Algorithm ---
  /// Implements Bresenham's line algorithm to get all cells between two points.
  /// This will draw straight lines horizontally, vertically, and diagonally.
  List<Offset> _getLineCells(Offset p1, Offset p2) {
    int row1 = p1.dx.toInt();
    int col1 = p1.dy.toInt();
    int row2 = p2.dx.toInt();
    int col2 = p2.dy.toInt();

    List<Offset> lineCells = [];
    int dRow = (row2 - row1).abs();
    int dCol = (col2 - col1).abs();
    int sRow = row1 < row2 ? 1 : -1;
    int sCol = col1 < col2 ? 1 : -1;
    int err = dCol - dRow;

    while (true) {
      lineCells.add(Offset(row1.toDouble(), col1.toDouble()));
      if (row1 == row2 && col1 == col2) break;
      int e2 = 2 * err;
      if (e2 > -dRow) {
        err -= dRow;
        col1 += sCol;
      }
      if (e2 < dCol) {
        err += dCol;
        row1 += sRow;
      }
    }
    return lineCells;
  }

  // --- MODIFIED: Word checking logic ---
  void checkSelectedWord() {
    if (_finalSelectedLine.isEmpty) return;

    String formedWord = "";
    for (var cell in _finalSelectedLine) {
      formedWord += grid[cell.dx.toInt()][cell.dy.toInt()];
    }
    formedWord = formedWord.toUpperCase();

    String reversedWord = formedWord.split('').reversed.join('');

    bool wordFound = false;
    String correctWord = "";

    if (words.contains(formedWord) && !foundWords.contains(formedWord)) {
      wordFound = true;
      correctWord = formedWord;
    } else if (words.contains(reversedWord) && !foundWords.contains(reversedWord)) {
      wordFound = true;
      correctWord = reversedWord;
    }

    if (wordFound) {
      setState(() {
        foundWords.add(correctWord);

        // Pick next color in cycle
        Color wordColor = wordColors[(foundWords.length - 1) % wordColors.length];

        for (var cell in _finalSelectedLine) {
          highlight[cell.dx.toInt()][cell.dy.toInt()] = true;
          cellColors[cell] = wordColor; // assign color
        }
      });

      if (foundWords.length == words.length) {
        _onLevelCompleted();
      }
    }

    setState(() {
      selectedCells.clear();
      _finalSelectedLine.clear();
    });
  }

  // ... (Your `showHelp` function is great, no changes needed)
  void showHelp() {
    // ...
    final remainingWords = words.where((word) => !foundWords.contains(word)).toList();
    if (remainingWords.isEmpty) return;

    final random = Random();
    final hintWord = remainingWords[random.nextInt(remainingWords.length)];

    outerLoop:
    for (int r = 0; r < grid.length; r++) {
      for (int c = 0; c < grid[0].length; c++) {
        if (grid[r][c] == hintWord[0]) {
          // Try all 8 directions to locate the full word
          List<List<int>> directions = [
            [0, 1], // right
            [0, -1], // left
            [1, 0], // down
            [-1, 0], // up
            [1, 1], // down-right
            [-1, -1], // up-left
            [1, -1], // down-left
            [-1, 1], // up-right
          ];

          for (var dir in directions) {
            int dr = dir[0];
            int dc = dir[1];
            int nr = r;
            int nc = c;
            int matchIndex = 0;
            List<Offset> tempCells = [];

            while (matchIndex < hintWord.length &&
                nr >= 0 &&
                nr < grid.length &&
                nc >= 0 &&
                nc < grid[0].length &&
                grid[nr][nc] == hintWord[matchIndex]) {
              tempCells.add(Offset(nr.toDouble(), nc.toDouble()));
              nr += dr;
              nc += dc;
              matchIndex++;
            }

            if (matchIndex == hintWord.length) {
              // Full word matched, highlight temporarily
              setState(() {
                for (var cell in tempCells) {
                  highlight[cell.dx.toInt()][cell.dy.toInt()] = true;
                }
              });
              Future.delayed(const Duration(seconds: 1), () {
                setState(() {
                  for (var cell in tempCells) {
                    highlight[cell.dx.toInt()][cell.dy.toInt()] = false;
                  }
                });
              });
              break outerLoop;
            }
          }
        }
      }
    }
  }
  // After completing a level
  Future<void> _onLevelCompleted() async {
    final categoryName = widget.categoryFile.split('/').last.split('.').first;
    final int nextLevel = widget.level + 1;

    await DBHelper().markLevelCompleted(categoryName, widget.level);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Colors.amber,
        behavior: SnackBarBehavior.floating,
        content: Text(
          "✨ +5 coins added to your wallet!",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        duration: Duration(seconds: 2),
      ),
    );


    final confettiController = ConfettiController(duration: const Duration(seconds: 2));
    confettiController.play();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Stack(
          alignment: Alignment.center,
          children: [
            AlertDialog(
              title: const Text(
                "🎉 Level Completed!",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: const Text("Superb! You’ve earned 5 coins 💰"),
              actions: [
                TextButton(
                  onPressed: () async {
                    confettiController.stop();
                    Navigator.pop(context);
                    Navigator.pop(context);
                    Navigator.pop(context);// sends true to refresh levels page
                  },
                  child: const Text("Back"),
                ),

                TextButton(
                  onPressed: () async {
                    confettiController.stop();
                    Navigator.pop(context);
                    Navigator.pop(context);

                    final data = await rootBundle.loadString(widget.categoryFile);
                    final jsonData = json.decode(data);
                    final levels = jsonData['levels'] as List;

                    if (nextLevel <= levels.length) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GamesScreen(
                            level: nextLevel,
                            categoryFile: widget.categoryFile,
                              category: widget.category
                          ),
                        ),
                      );
                    } else {
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (BuildContext dialogContext) {
                          return AlertDialog(
                            title: const Text("🏁 All Levels Completed!"),
                            content: const Text("Awesome! You’ve finished all levels."),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  // Close only the dialog using its own context
                                  Navigator.of(dialogContext).pop();

                                  // Then go back to Levels screen after a short delay
                                  Future.delayed(const Duration(milliseconds: 200), () {
                                    Navigator.pop(context, true); // Pop GameScreen and send refresh signal
                                  });
                                },
                                child: const Text("OK"),
                              ),
                            ],
                          );
                        },
                      );
                    }
                  },
                  child: const Text("Next Level →"),
                ),
              ],
            ),
            ConfettiWidget(
              confettiController: confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              colors: const [
                Colors.purple, Colors.green, Colors.blue, Colors.orange, Colors.pink
              ],
            ),
          ],
        );
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Level ${widget.level}'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: showHelp,
            tooltip: "Hint",
          ),
        ],
      ),
      body: grid.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
        builder: (context, constraints) {
          // We pass the actual size of the Container to the gesture handlers
          final gridSize = Size(constraints.maxWidth, constraints.maxHeight * 0.65);

          return Column(
            children: [
              // --- MODIFIED: Gesture Detector Logic ---
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (details) {
                  setState(() {
                    selectedCells.clear();
                    _startDragCell = _getCellIndexFromPosition(details.localPosition, gridSize);
                    selectedCells.add(_startDragCell!);
                  });
                },
                onPanUpdate: (details) {
                  if (_startDragCell == null) return;
                  final currentDragCell = _getCellIndexFromPosition(details.localPosition, gridSize);

                  //Calculate the line from start to current
                  final line = _getLineCells(_startDragCell!, currentDragCell);

                  setState(() {
                    selectedCells.clear();
                    selectedCells.addAll(line);
                  });
                },
                onPanEnd: (_) {
                  _finalSelectedLine = List.from(selectedCells);
                  checkSelectedWord();
                },
                child: Container(
                  height: gridSize.height,
                  width: double.infinity,
                  // The GridView is now just for display
                  child: GridView.builder(
                    // ... (Your GridView setup is perfect)
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: grid[0].length,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 2,
                    ),
                    itemCount: grid.length * grid[0].length,
                    itemBuilder: (context, index) {
                      final row = index ~/ grid[0].length;
                      final col = index % grid[0].length;

                      // Check if the current cell is in our Set of selected cells
                      bool isSelected = selectedCells.contains(Offset(row.toDouble(), col.toDouble()));
                      bool isHighlighted = highlight[row][col];

                      // ... (Your AnimatedContainer is perfect)
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: isHighlighted
                              ? (cellColors[Offset(row.toDouble(), col.toDouble())] ?? Colors.green)
                              : isSelected
                              ? Colors.deepPurple
                              : Colors.deepPurple.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border:
                          Border.all(color: Colors.deepPurple, width: 1),
                        ),
                        child: Center(
                          child: Text(
                            grid[row][col],
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isSelected || isHighlighted
                                  ? Colors.white
                                  : Colors.black,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // ... (Your word list UI is perfect, no changes needed)
              Expanded(child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade50,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Find these words:",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: words.map((word) {
                        final isFound = foundWords.contains(word);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color: isFound
                                ? Colors.green
                                : Colors.deepPurpleAccent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            word,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        );
                      }).toList(),
                    )
                  ],
                ),
              ),
              ),
            ],
          );
        },
      ),
    );
  }
}