import 'package:flutter/material.dart';
import 'disease_data.dart'; // Mengambil data dari file yang baru kita buat

class DiseaseInfoScreen extends StatelessWidget {
  const DiseaseInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Mengambil semua data penyakit dari database kita menjadi bentuk list
    final diseases = diseaseDatabase.values.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disease Information', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade700,
        centerTitle: true,
        elevation: 0,
      ),
      body: Container(
        color: Colors.grey.shade50,
        child: ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: diseases.length,
          itemBuilder: (context, index) {
            final disease = diseases[index];
            // Pisahkan gaya khusus untuk daun sehat
            final isHealthy = disease.name == 'Healthy Leaf';

            return Card(
              margin: const EdgeInsets.only(bottom: 16.0),
              elevation: 4,
              shadowColor: Colors.green.withOpacity(0.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: ExpansionTile(
                iconColor: Colors.green.shade700,
                collapsedIconColor: Colors.green.shade700,
                title: Text(
                  disease.name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: isHealthy ? Colors.green.shade700 : Colors.brown.shade700,
                  ),
                ),
                subtitle: Text(
                  isHealthy ? 'Ideal Condition' : 'Disease/Pest',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                leading: CircleAvatar(
                  backgroundColor: isHealthy ? Colors.green.shade100 : Colors.orange.shade100,
                  child: Icon(
                    isHealthy ? Icons.energy_savings_leaf : Icons.coronavirus,
                    color: isHealthy ? Colors.green.shade700 : Colors.orange.shade700,
                  ),
                ),
                childrenPadding: const EdgeInsets.all(16.0),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoSection(Icons.search, 'Cause', disease.cause),
                  _buildInfoSection(Icons.visibility, 'Symptoms', disease.symptoms),
                  _buildInfoSection(Icons.transform, 'Spread', disease.spread),
                  _buildInfoSection(Icons.medical_services, 'Treatment', disease.treatment),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // Widget bantuan untuk merapikan teks di dalam ExpansionTile
  Widget _buildInfoSection(IconData icon, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.green.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}