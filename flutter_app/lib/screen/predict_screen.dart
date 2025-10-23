import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PredictScreen extends StatelessWidget {
  const PredictScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        "Halaman Prediksi Saham",
        style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w500),
      ),
    );
  }
}
