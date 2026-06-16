// lib/diagnosis_result_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'disease_data.dart';

class DiagnosisResultScreen extends StatelessWidget {
  final File imageFile;
  final String diseaseName;
  final double confidence; // Kita pakai angka desimal agar mudah dicek < 50%
  final DiseaseInfo diseaseInfo;

  const DiagnosisResultScreen({
    super.key,
    required this.imageFile,
    required this.diseaseName,
    required this.confidence,
    required this.diseaseInfo,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLowConfidence = confidence < 50.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnosis Result', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade700,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: isLowConfidence
          // ── LOW CONFIDENCE VIEW (< 50%) ──────────────────────────────────
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Red X icon
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 64,
                        color: Colors.red.shade700,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Message
                    Text(
                      "Image not detected as a Mango Leaf.\nPlease provide another image.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade800,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            )
          // ── NORMAL RESULT VIEW (≥ 50%) ───────────────────────────────────
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Gambar yang discan
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(
                      imageFile,
                      height: 250,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 2. Kartu Hasil Utama
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Text(
                            diseaseName,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: diseaseName == 'Healthy Leaf' ? Colors.green.shade700 : Colors.brown.shade800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.green.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "Confidence: ${confidence.toStringAsFixed(1)}%",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. Detail Penyakit & Penanganan
                  const Text(
                    "Information & Treatment",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 10),

                  _buildDetailBox(Icons.search, "Cause", diseaseInfo.cause),
                  _buildDetailBox(Icons.visibility, "Symptoms", diseaseInfo.symptoms),
                  _buildDetailBox(Icons.medical_services, "Treatment Recommendations", diseaseInfo.treatment),

                  const SizedBox(height: 30),

                  // 4. Disclaimer
                  Center(
                    child: Text(
                      "* AI prediction results may be incorrect. Always consult with agricultural experts for confirmation.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade500, fontStyle: FontStyle.italic),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  // Widget bantuan untuk membuat kotak informasi
  Widget _buildDetailBox(IconData icon, String title, String content) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.green.shade600, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade700, height: 1.5),
          ),
        ],
      ),
    );
  }
}