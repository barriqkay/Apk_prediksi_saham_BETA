import 'package:flutter/material.dart';

class PredictionCard extends StatelessWidget {
  final double prediction;
  const PredictionCard({super.key, required this.prediction});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.show_chart, size: 60, color: Colors.indigo),
            const SizedBox(height: 10),
            Text(
              "Hasil Prediksi",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              prediction.toStringAsFixed(4),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: Colors.indigo),
            ),
          ],
        ),
      ),
    );
  }
}
