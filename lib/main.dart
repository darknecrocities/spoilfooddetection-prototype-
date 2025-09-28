import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'dart:math';

void main() {
  runApp(SpoilFoodApp());
}

class SpoilFoodApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spoil Food Detector',
      theme: ThemeData(primarySwatch: Colors.red),
      home: SpoilHomePage(),
    );
  }
}

class SpoilHomePage extends StatefulWidget {
  @override
  _SpoilHomePageState createState() => _SpoilHomePageState();
}

class _SpoilHomePageState extends State<SpoilHomePage> {
  File? _image;
  String _result = "No prediction yet";
  final ImagePicker _picker = ImagePicker();
  Interpreter? _interpreter;

  final List<String> _labels = [
    "freshapples",
    "freshbanana",
    "freshoranges",
    "rottenapples",
    "rottenbanana",
    "rottenoranges"
  ];

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset("lib/assets/food_classifier_quant_compatible.tflite");
      print("✅ Model loaded!");
    } catch (e) {
      print("❌ Failed to load model: $e");
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.camera);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
        _result = "Analyzing...";
      });
      await _predict(_image!);
    }
  }

  Future<void> _predict(File imageFile) async {
    try {
      // 1️⃣ Decode and resize image
      final rawImage = img.decodeImage(imageFile.readAsBytesSync())!;
      final resizedImage = img.copyResize(rawImage, width: 150, height: 150);

      // 2️⃣ Create nested input list [1,150,150,3]
      var input = [
        List.generate(150, (y) =>
            List.generate(150, (x) => [
              resizedImage.getPixelSafe(x, y).r / 255.0,
              resizedImage.getPixelSafe(x, y).g / 255.0,
              resizedImage.getPixelSafe(x, y).b / 255.0,
            ])
        )
      ];

      // 3️⃣ Prepare output buffer [1,6]
      var output = List.generate(1, (_) => List.filled(6, 0.0));

      // 4️⃣ Run inference
      _interpreter!.run(input, output);

      // 5️⃣ Get predicted index and confidence
      int predictedIndex = 0;
      double confidence = output[0][0];
      for (int i = 1; i < 6; i++) {
        if (output[0][i] > confidence) {
          confidence = output[0][i];
          predictedIndex = i;
        }
      }

      setState(() {
        _result =
        "Prediction: ${_labels[predictedIndex]}\nConfidence: ${(confidence * 100).toStringAsFixed(2)}%";
      });

    } catch (e) {
      print("Prediction failed: $e");
      setState(() {
        _result = "❌ Prediction failed: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Spoil Food Detector")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _image == null
                ? Text("Take a food photo to check freshness")
                : Image.file(_image!, height: 200),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _pickImage,
              child: Text("Capture Image"),
            ),
            SizedBox(height: 20),
            Text(
              _result,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }
}
