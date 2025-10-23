import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:flutter/services.dart';

class ApiService {
  // Menggunakan Firebase Firestore langsung tanpa backend API
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<List<Map<String, dynamic>>> getStockHistory([String ticker = 'GGRM']) async {
    try {
      final docRef = _firestore.collection('stock_history').doc(ticker);
      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data();
        if (data != null && data['data'] != null) {
          // Sort by date ascending
          final stockData = List<Map<String, dynamic>>.from(data['data']);
          stockData.sort((a, b) => a['Date'].compareTo(b['Date']));
          return stockData;
        }
      }

      // Jika tidak ada data di Firebase, gunakan data lokal dari CSV
      return await getStockHistoryFromCSV();
    } catch (e) {
      // Jika Firebase gagal, gunakan data lokal dari CSV
      return await getStockHistoryFromCSV();
    }
  }

  static Future<List<Map<String, dynamic>>> getStockHistoryFromCSV() async {
    try {
      // Load CSV data from assets using rootBundle
      final csvData = await rootBundle.loadString('assets/data/GGRM_data.csv');
      final csvTable = const CsvToListConverter().convert(csvData);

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

      return data;
    } catch (e) {
      throw Exception('Failed to load CSV data: $e');
    }
  }

  static Future<Map<String, dynamic>> predictStock(int days) async {
    try {
      final history = await getStockHistory();

      if (history.isEmpty) {
        throw Exception('No historical data available for prediction');
      }

      // Simple prediction algorithm: linear regression on last 30 days
      final recentData = history.length > 30 ? history.sublist(history.length - 30) : history;
      final prices = recentData.map((item) => item['Close'] as double).toList();

      // Calculate trend (slope)
      final n = prices.length;
      final sumX = List.generate(n, (i) => i).reduce((a, b) => a + b).toDouble();
      final sumY = prices.reduce((a, b) => a + b);
      final sumXY = List.generate(n, (i) => i * prices[i]).reduce((a, b) => a + b);
      final sumXX = List.generate(n, (i) => i * i).reduce((a, b) => a + b);

      final slope = (n * sumXY - sumX * sumY) / (n * sumXX - sumX * sumX);
      // final intercept = (sumY - slope * sumX) / n;

      // Generate predictions
      final lastPrice = prices.last;
      final predictions = <String, dynamic>{};

      for (int i = 1; i <= days; i++) {
        final predictedPrice = lastPrice + (slope * i);
        predictions['day_$i'] = predictedPrice > 0 ? predictedPrice : lastPrice;
      }

      return predictions;
    } catch (e) {
      throw Exception('Failed to predict stock prices: $e');
    }
  }

  // Fallback method jika Firebase tidak tersedia
  static Future<List<Map<String, dynamic>>> getStockHistoryFromAPI() async {
    // Fallback ke API jika diperlukan
    const String baseUrl = "http://10.0.2.2:5000";  // Android emulator
    final response = await http.get(Uri.parse("$baseUrl/get_history"));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success']) {
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception(data['error'] ?? 'Failed to fetch data');
      }
    } else {
      throw Exception("Error: ${response.statusCode}");
    }
  }
}
