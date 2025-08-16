import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:image/image.dart' as img;

void main() {
  runApp(MaterialApp(home: HomeScreen()));
}

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;

  Future<void> _captureAndDetectFace() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);

    if (image != null) {
      final File file = File(image.path);
      final InputImage inputImage = InputImage.fromFile(file);
      final faceDetector = GoogleMlKit.vision.faceDetector();
      final List<Face> faces = await faceDetector.processImage(inputImage);
      await faceDetector.close();

      if (faces.isNotEmpty) {
        setState(() {
          _imageFile = file;
        });
        _showMessage("✅ Face detected!");
      } else {
        _showMessage("❌ No face found.");
      }
    }
  }

  Future<void> _captureAndCheckQuality() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);

    if (image != null) {
      final File file = File(image.path);
      final bytes = await file.readAsBytes();
      final img.Image? decodedImage = img.decodeImage(bytes);

      if (decodedImage == null) {
        _showMessage("❌ Unable to decode image.");
        return;
      }

      final grayscale = img.grayscale(decodedImage);
      double sharpness = 0;
      int width = grayscale.width;
      int height = grayscale.height;

      for (int y = 0; y < height - 1; y++) {
        for (int x = 0; x < width - 1; x++) {
          final lum1 = grayscale.getPixel(x, y).luminance.toInt();
          final lumRight = grayscale.getPixel(x + 1, y).luminance.toInt();
          final lumDown = grayscale.getPixel(x, y + 1).luminance.toInt();

          int gx = lumRight - lum1;
          int gy = lumDown - lum1;

          sharpness += (gx * gx + gy * gy);
        }
      }

      sharpness = sharpness / (width * height);

      if (sharpness > 10) {
        setState(() {
          _imageFile = file;
        });
        _showMessage("✅ Good image quality.");
      } else {
        _showMessage("⚠️ Image is blurry.");
      }
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Open Native Camera & Check')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ElevatedButton.icon(
              icon: Icon(Icons.face),
              label: Text("Capture Face Photo"),
              onPressed: _captureAndDetectFace,
            ),
            SizedBox(height: 20),
            ElevatedButton.icon(
              icon: Icon(Icons.camera_alt),
              label: Text("Capture Environment Photo"),
              onPressed: _captureAndCheckQuality,
            ),
            SizedBox(height: 30),
            if (_imageFile != null)
              Column(
                children: [
                  Text("✅ Accepted Image", style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Image.file(_imageFile!, height: 300),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
