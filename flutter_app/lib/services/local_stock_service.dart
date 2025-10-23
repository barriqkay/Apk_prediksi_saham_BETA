import 'package:flutter/services.dart';
import 'package:csv/csv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LocalStockService {
  static final LocalStockService _instance = LocalStockService._internal();
  factory LocalStockService() => _instance;
  LocalStockService._internal();

  late FirebaseFirestore _firestore;

  Future<void> initialize() async {
    await Firebase.initializeApp();
    _firestore = FirebaseFirestore.instance;
  }

  Future<List<Map<String, dynamic>>> getStockHistory() async {
    try {
      // Try to load from bundled CSV first
      final csvData = await rootBundle.loadString('assets/data/GGRM_data.csv');
      final csvTable = CsvToListConverter().convert(csvData);

      // Convert CSV to list of maps
      List<Map<String, dynamic>> data = [];
      for (int i = 1; i < csvTable.length; i++) { // Skip header
        final row = csvTable[i];
        if (row.length >= 6) {
          data.add({
            'Date': row[0].toString(),
            'Open': double.tryParse(row[1].toString()) ?? 0.0,
            'High': double.tryParse(row[2].toString()) ?? 0.0,
            'Low': double.tryParse(row[3].toString()) ?? 0.0,
            'Close': double.tryParse(row[4].toString()) ?? 0.0,
            'Volume': int.tryParse(row[5].toString()) ?? 0,
          });
        }
      }

      // If CSV is empty, try Firebase
      if (data.isEmpty) {
        final snapshot = await _firestore.collection('stock_history').doc('GGRM').get();
        if (snapshot.exists) {
          data = List<Map<String, dynamic>>.from(snapshot.data()?['data'] ?? []);
        }
      }

      return data;
    } catch (e) {
      // Error loading stock history: $e
      return [];
    }
  }

  Future<Map<String, dynamic>> predictStock(int days) async {
    try {
      final stockData = await getStockHistory();
      if (stockData.isEmpty) {
        throw Exception('No stock data available for prediction');
      }

      // Prepare input data for the model
      // Model expects 60 timesteps with 5 features: [Open, High, Low, Close, Volume]
      List<List<double>> inputData = [];

      // Take last 60 days or pad with available data
      final recentData = stockData.length >= 60 ? stockData.sublist(stockData.length - 60) : stockData;

      for (var record in recentData) {
        inputData.add([
          record['Open']?.toDouble() ?? 0.0,
          record['High']?.toDouble() ?? 0.0,
          record['Low']?.toDouble() ?? 0.0,
          record['Close']?.toDouble() ?? 0.0,
          record['Volume']?.toDouble() ?? 0.0,
        ]);
      }

      // Pad to 60 timesteps if needed
      while (inputData.length < 60) {
        inputData.insert(0, [0.0, 0.0, 0.0, 0.0, 0.0]); // Pad with zeros at beginning
      }

      // For now, return a simple prediction based on last close price
      // In a real implementation, you'd use the TFLite model
      final lastClose = stockData.last['Close']?.toDouble() ?? 0.0;
      Map<String, dynamic> predictions = {};

      for (int i = 1; i <= days; i++) {
        // Simple prediction: add some random variation
        final variation = (lastClose * 0.02) * (i % 2 == 0 ? 1 : -1); // Alternate up/down
        predictions['day_$i'] = (lastClose + variation).toStringAsFixed(2);
      }

      return predictions;
    } catch (e) {
      // Error predicting stock: $e
      return {};
    }
  }
}
