import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import '../../core/download/download.dart';
import '../../core/colors.dart';
import '../../models/screening_model.dart';

class ScreeningResultsScreen extends StatelessWidget {
  final ScreeningModel result;

  const ScreeningResultsScreen({super.key, required this.result});

  Color _getRiskColor() {
    switch (result.riskLevel) {
      case 'High': return AppColors.error;
      case 'Medium': return AppColors.warning;
      case 'Inappropriate Image':
      case 'Invalid Image': return Colors.deepOrange;
      case 'Low': default: return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInappropriate = result.riskLevel.toLowerCase().contains('inappropriate') || result.riskLevel.toLowerCase().contains('invalid');

    return Scaffold(
      appBar: AppBar(title: const Text('Analysis Results')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _getRiskColor().withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _getRiskColor().withValues(alpha: 0.5), width: 2),
              ),
              child: Column(
                children: [
                  Icon(
                    isInappropriate
                        ? Icons.image_not_supported_outlined
                        : (result.riskLevel == 'Low' ? Icons.check_circle : Icons.warning_rounded),
                    size: 64,
                    color: _getRiskColor(),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isInappropriate ? 'Inappropriate Image' : 'Risk Level: ${result.riskLevel}',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(color: _getRiskColor(), fontSize: 24, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isInappropriate ? 'Status: Rejected by AI' : 'Confidence: ${result.confidence.toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text('Condition Details', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Text(result.conditionDetails, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 32),
            Text('AI Recommendations', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.primary)),
            const SizedBox(height: 16),
            ...result.aiRecommendations.map((rec) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(rec, style: Theme.of(context).textTheme.bodyLarge)),
                ],
              ),
            )),
            const SizedBox(height: 32),
            Text('Analyzed Image', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: result.imagePath.startsWith('data:image')
                  ? Image.memory(base64Decode(result.imagePath.split(',').last), height: 250, width: double.infinity, fit: BoxFit.cover)
                  : Image.network(
                      result.imagePath,
                      height: 250,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 250,
                        width: double.infinity,
                        color: Colors.grey.shade200,
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.image_not_supported, size: 64, color: Colors.grey),
                            SizedBox(height: 8),
                            Text('Image unavailable (stored offline)', style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () async {
                final geoUri = Uri.parse('geo:0,0?q=dental+hospitals+and+clinics');
                final webUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=dental+hospitals+and+clinics');
                try {
                  final launchedGeo = await launchUrl(geoUri, mode: LaunchMode.externalApplication);
                  if (!launchedGeo) {
                    await launchUrl(webUri, mode: LaunchMode.externalApplication);
                  }
                } catch (e) {
                  try {
                    await launchUrl(webUri, mode: LaunchMode.externalApplication);
                  } catch (err) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open map.')));
                    }
                  }
                }
              },
              icon: const Icon(Icons.local_hospital, color: Colors.white),
              label: const Text('Find Nearby Hospitals', style: TextStyle(color: Colors.white, fontSize: 16)),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final reportContent = '''
OraScan Report
-------------------------
Patient Name: ${result.patientDetails.name}
Age: ${result.patientDetails.age}
Symptoms: ${result.patientDetails.symptoms.isNotEmpty ? result.patientDetails.symptoms : 'None'}
Smoking Habit: ${result.patientDetails.smokingHabit}
Drinking Habit: ${result.patientDetails.drinkingHabit}

Risk Level: ${result.riskLevel}
Confidence Score: ${result.confidence.toStringAsFixed(1)}%

Clinical Findings:
${result.conditionDetails}

AI Recommendations:
${result.aiRecommendations.map((r) => "- $r").join('\n')}

Date of Screening: ${result.date.toString().split('.')[0]}
''';
                await downloadReportText('OraScan_Report_${result.patientDetails.name.replaceAll(' ', '_')}.txt', reportContent);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report ready!')));
                }
              },
              icon: const Icon(Icons.download, color: Colors.white),
              label: const Text('Download Report', style: TextStyle(color: Colors.white, fontSize: 16)),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.teal.shade700,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: AppColors.primary),
              ),
              child: const Text('Return to Dashboard', style: TextStyle(color: AppColors.primary, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
