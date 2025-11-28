import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;

import 'main.dart';

void workerEntryPoint(SendPort sendPort) {
  final receivePort = ReceivePort();
  sendPort.send(receivePort.sendPort);

  receivePort.listen((message) async {
    final String path = message[0];
    final SendPort reply = message[1];

    final processed = await heavyImageProcessing(path);
    reply.send(processed);
  });
}

Future<ImageData> heavyImageProcessing(String filePath) async {
  final file = File(filePath);
  final bytes = await file.readAsBytes();

  final imageSize = bytes.length;
  print('imageSize before: $imageSize');

  // Декодируем
  final original = img.decodeImage(bytes);
  if (original == null) throw Exception("Cannot decode image");

  // Обрезаем по центру (например, квадрат)
  final size = original.width < original.height ? original.width : original.height;

  final cropped = img.copyCrop(
    original,
    x: (original.width - size) ~/ 2,
    y: (original.height - size) ~/ 2,
    width: size,
    height: size,
  );
  // Сохраняем в новый файл
  final newPath = filePath.replaceFirst(".jpg", "_cropped.jpg");

  final newBytes = img.encodeJpg(cropped, quality: 50);
  print('imageSize after: ${newBytes.length}');
  await File(newPath).writeAsBytes(newBytes);

  return ImageData(newPath, newBytes.length);
}
