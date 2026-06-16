// lib/main.dart

import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

import 'disease_data.dart';
import 'disease_info_screen.dart';
import 'diagnosis_result_screen.dart';

// 1. STRUKTUR DATA
class ScanRecord {
  final File image;
  final String diseaseKey;
  final String diseaseName;
  final double confidence;
  final DateTime date;

  ScanRecord({
    required this.image,
    required this.diseaseKey,
    required this.diseaseName,
    required this.confidence,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'imagePath': image.path,
    'diseaseKey': diseaseKey,
    'diseaseName': diseaseName,
    'confidence': confidence,
    'date': date.toIso8601String(),
  };

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    return ScanRecord(
      image: File(json['imagePath']),
      diseaseKey: json['diseaseKey'],
      diseaseName: json['diseaseName'],
      confidence: json['confidence'],
      date: DateTime.parse(json['date']),
    );
  }
}

final ValueNotifier<List<ScanRecord>> scanHistoryNotifier = ValueNotifier([]);

// --- FUNGSI PENYIMPANAN & PENGHAPUSAN PERMANEN ---
Future<void> loadHistory() async {
  final prefs = await SharedPreferences.getInstance();
  final String? historyString = prefs.getString('scan_history');
  
  if (historyString != null) {
    final List<dynamic> decoded = jsonDecode(historyString);
    scanHistoryNotifier.value = decoded.map((item) => ScanRecord.fromJson(item)).toList();
  }
}

Future<void> saveHistory(List<ScanRecord> history) async {
  final prefs = await SharedPreferences.getInstance();
  final String encoded = jsonEncode(history.map((e) => e.toJson()).toList());
  await prefs.setString('scan_history', encoded);
}

// FUNGSI BARU: Menghapus satu item
Future<void> deleteHistoryItem(ScanRecord record) async {
  try {
    final currentList = List<ScanRecord>.from(scanHistoryNotifier.value);
    currentList.remove(record);
    scanHistoryNotifier.value = currentList;
    await saveHistory(currentList);
    
    // Hapus file fisik foto dari HP agar memori tidak penuh
    if (await record.image.exists()) {
      await record.image.delete();
    }
  } catch (e) {
    debugPrint("Error deleting item: $e");
  }
}

// FUNGSI BARU: Menghapus semua item
Future<void> clearAllHistory() async {
  try {
    // Hapus semua file fisik foto satu per satu
    for (var record in scanHistoryNotifier.value) {
      if (await record.image.exists()) {
        await record.image.delete();
      }
    }
    // Kosongkan list dan simpan keadaan kosong tersebut
    scanHistoryNotifier.value = [];
    await saveHistory([]);
  } catch (e) {
    debugPrint("Error deleting all history: $e");
  }
}
// -----------------------------------

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); 
  await loadHistory(); 
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mango Leaf Classifier',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          primary: Colors.green.shade700,
          secondary: Colors.lightGreen.shade400,
        ),
        scaffoldBackgroundColor: Colors.grey.shade50,
        useMaterial3: true,
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const ScanTab(),
    const HistoryTab(),
    const DiseaseInfoScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedItemColor: Colors.green.shade700,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.document_scanner), label: 'Scan'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Dictionary'),
        ],
      ),
    );
  }
}

class ScanTab extends StatefulWidget {
  const ScanTab({super.key});

  @override
  State<ScanTab> createState() => _ScanTabState();
}

class _ScanTabState extends State<ScanTab> {
  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _isModelLoaded = false;
  bool _isAnalyzing = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadModelAndLabels();
  }

  Future<void> _loadModelAndLabels() async {
    try {
      final labelData = await rootBundle.loadString('assets/labels.txt');
      _labels = labelData.split('\n').where((line) => line.trim().isNotEmpty).toList();
      _interpreter = await Interpreter.fromAsset('assets/mango_model_fp16.tflite');
      setState(() { _isModelLoaded = true; });
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  Future<void> _getImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() { _isAnalyzing = true; });
      await _analyzeImage(File(pickedFile.path));
    }
  }

  Future<void> _analyzeImage(File imageFile) async {
    if (_interpreter == null) return;

    try {
      final bytes = await imageFile.readAsBytes();
      final img.Image? decodedImage = img.decodeImage(bytes);
      if (decodedImage == null) throw Exception("Gagal membaca gambar");

      final img.Image resizedImage = img.copyResize(decodedImage, width: 224, height: 224);

      var inputTensor = List.generate(1, (i) => List.generate(224, (y) => List.generate(224, (x) {
        final pixel = resizedImage.getPixel(x, y);
        return [pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()];
      })));

      var outputTensor = List.generate(1, (i) => List.filled(5, 0.0));
      _interpreter!.run(inputTensor, outputTensor);

      final List<double> results = outputTensor[0];
      double highestProb = 0.0;
      int highestIndex = -1;

      for (int i = 0; i < results.length; i++) {
        if (results[i] > highestProb) {
          highestProb = results[i];
          highestIndex = i;
        }
      }

      setState(() { _isAnalyzing = false; });

      if (highestIndex != -1) {
        double confidenceValue = highestProb * 100;
        String rawDiseaseKey = _labels[highestIndex].replaceAll('_', ' ').trim();
        
        DiseaseInfo? detailInfo = diseaseDatabase[rawDiseaseKey];
        detailInfo ??= DiseaseInfo(
            name: rawDiseaseKey,
            cause: "Data tidak ditemukan",
            symptoms: "-", spread: "-", treatment: "-"
        );

        final directory = await getApplicationDocumentsDirectory();
        final String newFileName = 'scan_${DateTime.now().millisecondsSinceEpoch}.png';
        final File permanentImage = await imageFile.copy('${directory.path}/$newFileName');

        // Hanya simpan ke history jika confidence >= 50%
        if (confidenceValue >= 50.0) {
          final newRecord = ScanRecord(
            image: permanentImage,
            diseaseKey: rawDiseaseKey,
            diseaseName: detailInfo.name,
            confidence: confidenceValue,
            date: DateTime.now(),
          );

          final updatedList = [...scanHistoryNotifier.value, newRecord];
          scanHistoryNotifier.value = updatedList;
          await saveHistory(updatedList);
        }

        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DiagnosisResultScreen(
              imageFile: permanentImage,
              diseaseName: detailInfo!.name,
              confidence: confidenceValue,
              diseaseInfo: detailInfo,
            ),
          ),
        );
      }
    } catch (e) {
      setState(() { _isAnalyzing = false; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error analisis: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mango Leaf Disease Detector', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.primary,
        centerTitle: true,
      ),
      body: Center(
        child: _isAnalyzing 
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text("Analyzing image...", style: TextStyle(color: Colors.green.shade700, fontSize: 16)),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.energy_savings_leaf, size: 100, color: Colors.green.shade200),
                const SizedBox(height: 20),
                const Text("AI System is ready to use", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                const Text("Choose an image from the camera or gallery", style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isModelLoaded ? () => _getImage(ImageSource.camera) : null,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Camera'),
                      style: ElevatedButton.styleFrom(
                        foregroundColor: Colors.white, backgroundColor: Colors.green.shade600,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                      ),
                    ),
                    const SizedBox(width: 20),
                    OutlinedButton.icon(
                      onPressed: _isModelLoaded ? () => _getImage(ImageSource.gallery) : null,
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Gallery'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green.shade700,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                        side: BorderSide(color: Colors.green.shade600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
      ),
    );
  }
}

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade700,
        centerTitle: true,
      ),
      body: ValueListenableBuilder<List<ScanRecord>>(
        valueListenable: scanHistoryNotifier,
        builder: (context, historyList, child) {
          if (historyList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text("No scan history available", style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                ],
              ),
            );
          }

          final reversedList = historyList.reversed.toList();
          return Column(
        children: [
          // BANNER INFO
          Container(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.swipe_left, color: Colors.red.shade600, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Swipe left on an item to delete it",
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: reversedList.length,
            itemBuilder: (context, index) {
              final record = reversedList[index];

              // WIDGET DISMISSIBLE: Untuk fitur Swipe-to-Delete
              return Dismissible(
                key: Key(record.date.toIso8601String()), // Kunci unik
                direction: DismissDirection.endToStart, // Hanya bisa digeser dari kanan ke kiri
                background: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete_forever, color: Colors.white, size: 30),
                ),
                // Konfirmasi sebelum benar-benar dihapus
                confirmDismiss: (direction) async {
                  return await showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text("Delete History?"),
                      content: const Text("Are you sure you want to delete these scan results?"),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text("Cancel")),
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          child: const Text("Delete", style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                },
                onDismissed: (direction) {
                  deleteHistoryItem(record); // Panggil fungsi hapus
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Scan history successfully deleted")),
                  );
                },
                child: Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(record.image, width: 60, height: 60, fit: BoxFit.cover),
                    ),
                    title: Text(record.diseaseName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          "Accuracy: ${record.confidence.toStringAsFixed(1)}%",
                          style: TextStyle(color: Colors.green.shade600, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "${record.date.day}/${record.date.month}/${record.date.year} ${record.date.hour}:${record.date.minute}",
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      DiseaseInfo? detailInfo = diseaseDatabase[record.diseaseKey] ?? diseaseDatabase['Healthy']; 
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DiagnosisResultScreen(
                            imageFile: record.image,
                            diseaseName: record.diseaseName,
                            confidence: record.confidence,
                            diseaseInfo: detailInfo!,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          )
          )
        ]
          );
        },
      ),
      // FLOATING ACTION BUTTON: Tombol Mengambang untuk "Hapus Semua"
      floatingActionButton: ValueListenableBuilder<List<ScanRecord>>(
        valueListenable: scanHistoryNotifier,
        builder: (context, historyList, child) {
          // Tombol hanya muncul jika riwayat tidak kosong
          if (historyList.isEmpty) return const SizedBox.shrink();
          
          return FloatingActionButton.extended(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Delete All Scan History?"),
                  content: const Text("This action cannot be undone and all scan images will be deleted from your device's memory."),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
                    ElevatedButton(
                      onPressed: () {
                        clearAllHistory();
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("All scan history has been deleted")),
                        );
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text("Delete All", style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.delete_sweep),
            label: const Text("Delete All"),
            backgroundColor: Colors.red.shade600,
            foregroundColor: Colors.white,
          );
        },
      ),
    );
  }
}