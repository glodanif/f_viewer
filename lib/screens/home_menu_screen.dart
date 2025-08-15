import 'package:flutter/material.dart';
import 'grid_screen.dart';

class HomeMenuScreen extends StatelessWidget {
  const HomeMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Grid Layout')),
      body: Center(
        child: Column(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    ElevatedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const GridScreen(rows: 1, columns: 1),
          ),
        );
      },
      child: const Text('1x1'),
    ),
    const SizedBox(height: 16),
    ElevatedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const GridScreen(rows: 1, columns: 3),
          ),
        );
      },
      child: const Text('3x1'),
    ),
    const SizedBox(height: 16),
    ElevatedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const GridScreen(rows: 2, columns: 2),
          ),
        );
      },
      child: const Text('2x2'),
    ),
    const SizedBox(height: 16),
    ElevatedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const GridScreen(rows: 3, columns: 3),
          ),
        );
      },
      child: const Text('3x3'),
    ),
    const SizedBox(height: 16),
    ElevatedButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const GridScreen(rows: 2, columns: 6),
          ),
        );
      },
      child: const Text('6x2'),
    ),
  ],
)
      ),
    );
  }
}
