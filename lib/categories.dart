import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'levels_screen.dart'; // GameScreen with levels
import 'databasehelper.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  Map<String, dynamic> wordCategories = {};

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    final categories = [
      'animals',
      'colors',
      'countries',
      'flowers',
      'food',
      'fruits',
      'furniture',
      'programming',
      'vehicles',
      'weather'
    ]; // Add all JSON file names here
    for (var category in categories) {
      final jsonString = await rootBundle.loadString(
          'asset/word_search_data/$category.json');
      final data = json.decode(jsonString);
      wordCategories[category] =
      data['levels']; // Store all levels for each category
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final categories = wordCategories.keys.toList();

    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<int>(
          future: DBHelper().getCoins(),
          builder: (context, snapshot) {
            final coins = snapshot.data ?? 0;
            return Text(
              "Coins: $coins 🪙",
              style: const TextStyle(fontWeight: FontWeight.bold),
            );
          },
        ),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
      ),
      body: wordCategories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(12.0),
        child: GridView.builder(
          itemCount: categories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
          ),
          itemBuilder: (context, index) {
            final category = categories[index];
            final colorList = [
              Colors.pinkAccent,
              Colors.blueAccent,
              Colors.greenAccent,
              Colors.orangeAccent,
              Colors.purpleAccent,
              Colors.tealAccent,
              Colors.redAccent,
              Colors.indigoAccent,
            ];
            final color = colorList[index % colorList.length];
            final totalLevels = (wordCategories[category] as List).length;

            return FutureBuilder<int>(
              future: DBHelper().getCompletedLevels(category).then((list) => list.length),
              builder: (context, snapshot) {
                final completed = snapshot.data ?? 0;

                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    final levels = List<List<String>>.from(
                      wordCategories[category]
                          .map((lvl) => List<String>.from(lvl['words'])),
                    );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GameScreen(
                              category: category,
                              levels: levels,
                            ),
                      ),
                    ).then((_) => setState(() {})); // Refresh after return
                  },
                  child: Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 5,
                    color: color.withOpacity(0.9),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          category.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Completed: $completed / $totalLevels",
                          style: const TextStyle(
                              color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}