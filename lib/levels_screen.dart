import 'package:flutter/material.dart';
import 'game_screen.dart'; // A new screen to play the crossword
import 'databasehelper.dart';

class GameScreen extends StatefulWidget {
  final String category;
  final List<List<String>> levels;

  const GameScreen({super.key, required this.category, required this.levels});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late Future<List<int>> completedLevelsFuture;

  @override
  void initState() {
    super.initState();
    completedLevelsFuture = DBHelper().getCompletedLevels(widget.category);
  }

  Future<void> _refreshOnReturn() async {
    setState(() {
      completedLevelsFuture = DBHelper().getCompletedLevels(widget.category);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Select Level - ${widget.category[0].toUpperCase() + widget.category.substring(1)}'),
        backgroundColor: Colors.indigo,
        centerTitle: true,
      ),
      body: FutureBuilder<List<int>>(
    future: completedLevelsFuture,
        builder: (context, snapshot) {
          final completedLevels = snapshot.data ?? [];

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: widget.levels.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
            ),
            itemBuilder: (context, index) {
              final levelNumber = index + 1;
              final isUnlocked = levelNumber == 1 ||
                  completedLevels.contains(levelNumber - 1) ||
                  completedLevels.contains(levelNumber);


              return GestureDetector(
                onTap: isUnlocked
                    ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GamesScreen(
                        level: levelNumber,
                        categoryFile: 'asset/word_search_data/${widget.category}.json',
                        category: widget.category,
                      ),
                    ),
                  ).then((value) {
                    if (value == true) {
                      _refreshOnReturn();
                    }
                  });
                }
                    : null,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: isUnlocked
                        ? LinearGradient(colors: [Colors.indigo.shade400, Colors.indigo.shade700])
                        : LinearGradient(colors: [Colors.grey.shade400, Colors.grey.shade600]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: isUnlocked
                        ? Text(
                      'Level $levelNumber',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    )
                        : const Icon(Icons.lock, color: Colors.white, size: 32),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}