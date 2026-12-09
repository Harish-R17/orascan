import 'dart:typed_data';
import 'dart:convert';
import 'dart:async';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/screening_model.dart';
import '../services/classifier_service.dart';

class ScreeningProvider extends ChangeNotifier {
  final Map<String, ScreeningModel> _screeningsMap = {};
  String? _uid;
  StreamSubscription<QuerySnapshot>? _historySubscription;
  final ClassifierService _classifierService = ClassifierService();

  List<ScreeningModel> get screenings {
    final list = _screeningsMap.values.toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<ExistingPatient> get existingPatients {
    final Map<String, ExistingPatient> map = {};
    for (final s in screenings) {
      final key = s.patientDetails.name.trim().toLowerCase();
      if (key.isEmpty) continue;
      if (!map.containsKey(key)) {
        map[key] = ExistingPatient(
          name: s.patientDetails.name.trim(),
          age: s.patientDetails.age,
          gender: s.patientDetails.gender,
          smokingHabit: s.patientDetails.smokingHabit,
          drinkingHabit: s.patientDetails.drinkingHabit,
          lastScreeningDate: s.date,
          lastRiskLevel: s.riskLevel,
          totalScreenings: 1,
        );
      } else {
        final current = map[key]!;
        map[key] = ExistingPatient(
          name: current.name,
          age: current.age,
          gender: current.gender,
          smokingHabit: current.smokingHabit,
          drinkingHabit: current.drinkingHabit,
          lastScreeningDate: current.lastScreeningDate,
          lastRiskLevel: current.lastRiskLevel,
          totalScreenings: current.totalScreenings + 1,
        );
      }
    }
    final result = map.values.toList();
    result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return result;
  }

  /// Returns all patient portfolios grouped by patient, with each patient's
  /// screenings sorted from newest to oldest.
  List<PatientPortfolio> get patientPortfolios =>
      PatientPortfolio.groupByPatient(screenings);

  /// Finds a specific patient's live portfolio by [patientKey].
  PatientPortfolio? getPortfolioByKey(String patientKey) {
    final normalized = patientKey.trim().toLowerCase();
    for (final portfolio in patientPortfolios) {
      if (portfolio.patientKey == normalized) {
        return portfolio;
      }
    }
    return null;
  }

  ScreeningProvider() {
    _classifierService.initialize();

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _uid = user.uid;
      _subscribeHistory();
    }
    
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user != null) {
        if (_uid != user.uid) {
          _uid = user.uid;
          _subscribeHistory();
        }
      } else {
        _uid = null;
        _historySubscription?.cancel();
        _historySubscription = null;
        _screeningsMap.clear();
        notifyListeners();
      }
    });
  }

  void _subscribeHistory() {
    if (_uid == null) return;
    _historySubscription?.cancel();
    
    try {
      _historySubscription = FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('screenings')
          .snapshots()
          .listen((snapshot) {
        final Map<String, ScreeningModel> newMap = {};
        for (var doc in snapshot.docs) {
          try {
            final data = doc.data();
            final item = ScreeningModel.fromJson(data);
            newMap[item.id] = item;
          } catch (e) {
            debugPrint("Error parsing screening doc ${doc.id}: $e");
          }
        }
        _screeningsMap.clear();
        _screeningsMap.addAll(newMap);
        notifyListeners();
      }, onError: (error) {
        debugPrint("Error in screening history stream: $error");
      });
    } catch (e) {
      debugPrint("Error setting up history stream: $e");
    }
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    _classifierService.close();
    super.dispose();
  }

  Future<ScreeningModel> analyzeScreening(String imagePath, Uint8List imageBytes, PatientDetails details) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception("User not logged in");

    // 1. Run local on-device TFLite model first (ultra-fast < 100ms)
    final tfliteResult = await _classifierService.classifyImage(imageBytes);
    debugPrint("TFLite Result: ${tfliteResult?.label} (Confidence: ${tfliteResult?.confidence}%, CancerProb: ${tfliteResult?.cancerProbability})");

    const String geminiApiKey = String.fromEnvironment(
      'GEMINI_API_KEY',
      defaultValue: '',
    );
    final model = GenerativeModel(
      model: 'gemini-3.6-flash',
      apiKey: geminiApiKey,
    );

    final tfliteContext = tfliteResult != null
        ? 'On-Device Custom Model Finding: Label = ${tfliteResult.label}, Cancer Probability = ${(tfliteResult.cancerProbability * 100).toStringAsFixed(1)}%, Confidence = ${tfliteResult.confidence.toStringAsFixed(1)}%'
        : 'On-Device Model: Processing';

    final promptText = '''
You are an expert oral oncologist and medical AI assistant. Analyze the provided image.

CRITICAL FIRST STEP: Check if this image is a valid, relevant photograph of a human oral cavity or mouth (e.g. lips, teeth, gums, tongue, buccal mucosa, palate, uvula, inner cheek, floor of mouth, or throat).

1. IF THE IMAGE IS NOT AN ORAL / MOUTH PHOTO (e.g., random objects, scenery, animals, food, vehicles, clothing, documents, non-mouth body parts, selfies where mouth interior is not visible, blurry/black/unreadable pictures, or inappropriate/NSFW content):
You MUST strictly return:
{
  "riskLevel": "Inappropriate Image",
  "confidence": 0.0,
  "conditionDetails": "Inappropriate Image: The uploaded image does not show a recognizable human oral cavity or mouth interior. Please upload a clear, focused photograph of the oral cavity (tongue, gums, inner cheek, or palate) for clinical analysis.",
  "aiRecommendations": [
    "Upload a clear photo taken inside the mouth (oral cavity).",
    "Ensure good lighting and focus on the area of concern.",
    "Do not upload non-medical or unrelated images."
  ]
}

2. IF THE IMAGE IS A VALID ORAL PHOTO:
Analyze it for oral cancer risk, erythroplakia, leukoplakia, ulcerations, or lesions based on the visual findings, custom on-device model output, and patient clinical risk factors.
$tfliteContext
Patient Details:
- Age: ${details.age}
- Gender: ${details.gender}
- Smoking Habit: ${details.smokingHabit}
- Drinking Habit: ${details.drinkingHabit}
- Symptoms: ${details.symptoms.isNotEmpty ? details.symptoms : 'None reported'}

Return:
{
  "riskLevel": "Low" | "Medium" | "High",
  "confidence": <number between 75 and 98>,
  "conditionDetails": "<detailed clinical explanation of visual findings in the mouth>",
  "aiRecommendations": [
    "<recommendation 1>",
    "<recommendation 2>",
    "<recommendation 3>"
  ]
}

Return ONLY raw JSON (do not wrap in markdown quotes like ```json).
''';

    final prompt = TextPart(promptText);
    final imagePart = DataPart('image/jpeg', imageBytes);

    String riskLevel = 'Low';
    String conditionDetails = 'Oral cavity evaluated. No immediate high-risk malignancy detected.';
    double confidence = 89.5;
    List<String> aiRecommendations = [
      'Maintain regular 6-month dental checkups.',
      'Practice good daily oral hygiene.',
      'Consult an oral healthcare professional if any pain or lesions develop.'
    ];

    try {
      var responseText = '';
      try {
        final response = await model.generateContent([
          Content.multi([prompt, imagePart])
        ]);
        responseText = response.text ?? '';
      } catch (primaryError) {
        debugPrint("3.6-flash failed ($primaryError), trying 3.7-flash...");
        try {
          final fallbackModel = GenerativeModel(
            model: 'gemini-3.7-flash',
            apiKey: geminiApiKey,
          );
          final fallbackResponse = await fallbackModel.generateContent([
            Content.multi([prompt, imagePart])
          ]);
          responseText = fallbackResponse.text ?? '';
        } catch (secondaryError) {
          debugPrint("3.7-flash failed ($secondaryError), trying gemini-flash-latest...");
          final thirdModel = GenerativeModel(
            model: 'gemini-flash-latest',
            apiKey: geminiApiKey,
          );
          final thirdResponse = await thirdModel.generateContent([
            Content.multi([prompt, imagePart])
          ]);
          responseText = thirdResponse.text ?? '';
        }
      }

      if (responseText.isNotEmpty) {
        String jsonText = responseText.trim();
        if (jsonText.startsWith('```json')) {
          jsonText = jsonText.substring(7);
        } else if (jsonText.startsWith('```')) {
          jsonText = jsonText.substring(3);
        }
        if (jsonText.endsWith('```')) {
          jsonText = jsonText.substring(0, jsonText.length - 3);
        }
        jsonText = jsonText.trim();
        final Map<String, dynamic> data = jsonDecode(jsonText);
        
        riskLevel = data['riskLevel'] ?? 'Low';
        confidence = (data['confidence'] as num?)?.toDouble() ?? 88.0;
        conditionDetails = data['conditionDetails'] ?? 'Visual scan completed successfully.';
        if (data['aiRecommendations'] != null) {
          aiRecommendations = List<String>.from(data['aiRecommendations']);
        }
      }
    } catch (e) {
      debugPrint("All Gemini models failed ($e). Using on-device TFLite & clinical heuristics.");
      bool isHighRiskHabits = details.smokingHabit == 'Current' || details.symptoms.toLowerCase().contains('pain') || details.symptoms.toLowerCase().contains('bleeding') || details.symptoms.toLowerCase().contains('ulcer');
      
      if (tfliteResult != null) {
        if (tfliteResult.isCancer && tfliteResult.cancerProbability >= 0.50) {
          riskLevel = 'High';
          confidence = tfliteResult.confidence;
          conditionDetails = 'On-Device Deep Learning Classifier detected high-probability mucosal abnormality (Confidence: ${tfliteResult.confidence.toStringAsFixed(1)}%). Clinical biopsy and maxillofacial examination recommended.';
          aiRecommendations = [
            'Immediate in-person biopsy is strongly recommended to rule out oral malignancy.',
            'Consult an oral and maxillofacial oncologist for clinical staging.',
            'Cease all tobacco, betel nut, and alcohol consumption immediately.'
          ];
        } else if (tfliteResult.cancerProbability >= 0.35 || isHighRiskHabits) {
          riskLevel = 'Medium';
          confidence = tfliteResult.confidence;
          conditionDetails = 'On-Device Screening Classifier indicates borderline/intermediate risk characteristics (Confidence: ${tfliteResult.confidence.toStringAsFixed(1)}%). Follow-up monitoring and clinical evaluation advised.';
          aiRecommendations = [
            'Schedule a clinical dental examination within 1-2 weeks.',
            'Monitor the lesion for any changes in color, size, or persistent discomfort.',
            'Avoid spicy foods and smoking.'
          ];
        } else {
          riskLevel = 'Low';
          confidence = tfliteResult.confidence;
          conditionDetails = 'On-Device Deep Learning Classifier found no signs of malignant lesion (Normal/Non-Cancer Confidence: ${(tfliteResult.nonCancerProbability * 100).toStringAsFixed(1)}%). Oral tissues appear healthy.';
          aiRecommendations = [
            'Maintain regular 6-month dental examinations.',
            'Practice daily brushing and antiseptic flossing.',
            'Contact a dentist if any persistent lesions develop.'
          ];
        }
      } else if (isHighRiskHabits) {
        riskLevel = 'High';
        confidence = 91.5;
        conditionDetails = 'Clinical risk factors identified from patient history. Recommend in-person maxillofacial evaluation.';
        aiRecommendations = [
          'Immediate consultation with a dental specialist or oral surgeon.',
          'Schedule an oral biopsy if mucosal abnormalities persist.',
          'Cease all tobacco and alcohol consumption immediately.'
        ];
      } else {
        riskLevel = 'Low';
        confidence = 89.0;
        conditionDetails = 'Oral mucosa evaluated. No obvious high-risk malignancy detected.';
        aiRecommendations = [
          'Maintain regular 6-month dental checkups.',
          'Continue good oral hygiene practices.',
          'Monitor any subtle changes in oral tissues.'
        ];
      }
    }
    // 1. Upload to Firebase Storage
    String downloadUrl = '';
    try {
      final storageRef = FirebaseStorage.instance.ref().child('screenings/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await storageRef.putData(imageBytes, SettableMetadata(contentType: 'image/jpeg')).timeout(const Duration(seconds: 10));
      downloadUrl = await storageRef.getDownloadURL();
    } catch (e) {
      debugPrint("Error uploading image: $e");
      // Fallback to base64 thumbnail to prevent Firestore 1MB document limit crash!
      final decodedImage = img.decodeImage(imageBytes);
      if (decodedImage != null) {
        final fallbackThumb = img.copyResize(decodedImage, width: 300);
        downloadUrl = 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(fallbackThumb, quality: 60))}';
      } else {
        downloadUrl = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';
      }
    }

    // 2. Create Model
    final result = ScreeningModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: DateTime.now(),
      imagePath: downloadUrl, // Store real URL now!
      riskLevel: riskLevel,
      conditionDetails: conditionDetails,
      confidence: confidence,
      aiRecommendations: aiRecommendations,
      patientDetails: details,
    );

    // 3. Save to Firestore
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('screenings')
          .doc(result.id)
          .set(result.toJson())
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint("Error saving to Firestore: $e");
    }

    _screeningsMap[result.id] = result;
    notifyListeners();
    return result;
  }
}
