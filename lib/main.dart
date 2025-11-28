import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:testapp/image_worker.dart';

import 'isolate_pool.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final pool = IsolatePool(3);
  await pool.init(workerEntryPoint);

  runApp(App(pool: pool));
}

class App extends StatelessWidget {
  const App({super.key, required this.pool});

  final IsolatePool pool;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: HomePage(pool: pool));
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.pool});

  final IsolatePool pool;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ImagePicker picker = ImagePicker();
  List<File> originals = [];
  List<ImageData> processed = [];
  bool isLoading = false;

  Future<void> _pickPhotos() async {
    setState(() => isLoading = true);
    final picked = await picker.pickMultiImage();
    if (picked.isNotEmpty) {
      originals = picked.map((p) => File(p.path)).toList();
    }

    final futures = picked.map((p) => widget.pool.run<ImageData>(p.path));

    final results = await Future.wait(futures);

    processed = results.map((val) => ImageData(val.path, val.size)).toList();

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: isLoading ? null : _pickPhotos,
                  child: Text("Выбрать фото"),
                ),
                const SizedBox(height: 20),
                if (isLoading) CircularProgressIndicator(),
                if (processed.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text("Processed"),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: processed
                        .map(
                          (f) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [Image.file(File(f.path!), height: 120), Text(f.sizeText)],
                          ),
                        )
                        .toList(),
                  ),
                ],

                if (processed.isNotEmpty) ...[
                  Text('кол фото:${processed.length}, размер: ${getImagesSize(processed)}'),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ImageData {
  final String? path;
  final int? size;

  const ImageData(this.path, this.size);

  double get sizeInMB => size! / (1024 * 1024);

  // Размер в килобайтах
  double get sizeInKB => size! / 1024;

  // Размер с текстом
  String get sizeText {
    if (sizeInMB >= 1) {
      return '${sizeInMB.toStringAsFixed(2)} MB';
    } else {
      return '${sizeInKB.toStringAsFixed(2)} KB';
    }
  }
}

String getImagesSize(List<ImageData> processed) {
  if (processed.isEmpty) return '0 KB';
  final totalBytes = processed.fold<int>(0, (sum, item) => sum + (item.size ?? 0));
  final totalMB = totalBytes / (1024 * 1024);
  if (totalMB >= 1) {
    return '${totalMB.toStringAsFixed(2)} MB';
  } else {
    final totalKB = totalBytes / 1024;
    return '${totalKB.toStringAsFixed(2)} KB';
  }
}
