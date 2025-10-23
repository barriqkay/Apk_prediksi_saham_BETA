// lib/screen/home_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_app_new/screen/history_screen.dart';
import 'package:stock_app_new/services/api_service.dart';
import 'package:stock_app_new/widgets/prediction_card.dart';
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  double? _prediction;
  bool _isLoading = false;
  List<double> chartData = [];

  Future<void> _predict() async {
    setState(() => _isLoading = true);
    try {
      final result = await ApiService.predictStock(1);
      final predictionValue = (result['day_1'] as num?)?.toDouble();

      if (!mounted) return;

      setState(() {
        _prediction = predictionValue;
        if (predictionValue != null) chartData.add(predictionValue);
      });

      final prefs = await SharedPreferences.getInstance();
      final history = prefs.getStringList('history') ?? [];
      final newItem = jsonEncode({
        'input': _controller.text.isEmpty
            ? 'Prediksi harga saham harian'
            : _controller.text,
        'output': predictionValue,
        'date': DateTime.now().toString(),
      });
      history.insert(0, newItem);
      await prefs.setStringList('history', history);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memprediksi: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildLineChart() {
    if (chartData.isEmpty) {
      return const Center(
        child: Text(
          "Belum ada data grafik",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      );
    }

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.indigo, width: 1),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(
              chartData.length,
              (index) => FlSpot(index.toDouble(), chartData[index]),
            ),
            isCurved: true,
            color: Colors.indigo,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.indigo.withValues(alpha: 0.25),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Prediksi Saham',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              if (!mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: "Masukkan fitur saham (opsional)",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: _isLoading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.trending_up),
              label: const Text("Prediksi Sekarang"),
              onPressed: _isLoading ? null : _predict,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 25),
            if (_prediction != null) PredictionCard(prediction: _prediction!),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[900] : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    if (!isDark)
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                  ],
                ),
                child: _buildLineChart(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
