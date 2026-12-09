import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/colors.dart';
import '../../models/screening_model.dart';
import '../../providers/screening_provider.dart';
import '../../widgets/custom_button.dart';
import 'screening_results_screen.dart';

class NewScreeningScreen extends StatefulWidget {
  final ExistingPatient? existingPatient;

  const NewScreeningScreen({super.key, this.existingPatient});

  @override
  State<NewScreeningScreen> createState() => _NewScreeningScreenState();
}

class _NewScreeningScreenState extends State<NewScreeningScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _symptomsController = TextEditingController();
  
  String? _gender;
  String _smokingHabit = 'Never';
  String _drinkingHabit = 'Never';
  
  XFile? _image;
  final _picker = ImagePicker();
  bool _isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingPatient != null) {
      _nameController.text = widget.existingPatient!.name;
      _ageController.text = widget.existingPatient!.age > 0 ? widget.existingPatient!.age.toString() : '';
      _gender = widget.existingPatient!.gender;
      _smokingHabit = widget.existingPatient!.smokingHabit;
      _drinkingHabit = widget.existingPatient!.drinkingHabit;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _symptomsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _image = pickedFile;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera access failed or denied. Please upload from gallery instead. Error: $e')),
        );
        if (source == ImageSource.camera) {
          _pickImage(ImageSource.gallery);
        }
      }
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Upload from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _analyze() async {
    if (_isAnalyzing) return;
    final cleanName = _nameController.text.trim();
    final parsedAge = int.tryParse(_ageController.text.trim());
    if (_image == null || cleanName.isEmpty || _gender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields and upload an image')),
      );
      return;
    }
    if (parsedAge == null || parsedAge < 1 || parsedAge > 130) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid patient age between 1 and 130')),
      );
      return;
    }

    setState(() => _isAnalyzing = true);
    final provider = context.read<ScreeningProvider>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      final details = PatientDetails(
        name: cleanName,
        age: parsedAge,
        gender: _gender!,
        smokingHabit: _smokingHabit,
        drinkingHabit: _drinkingHabit,
        symptoms: _symptomsController.text.trim(),
      );

      final bytes = await _image!.readAsBytes();
      final result = await provider.analyzeScreening(_image!.path, bytes, details);

      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ScreeningResultsScreen(result: result)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Analysis failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildTextField(String label, String hint, TextEditingController controller, {TextInputType? keyboardType, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.black26),
            filled: true,
            fillColor: AppColors.background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.primary, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text('New Screening'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.existingPatient != null)
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                      child: Text(
                        widget.existingPatient!.name.trim().isNotEmpty
                            ? widget.existingPatient!.name.trim()[0].toUpperCase()
                            : 'P',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              const Text(
                                'Existing Patient',
                                style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${widget.existingPatient!.totalScreenings} prior records',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.existingPatient!.name,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Demographics pre-filled. Update symptoms or habits if changed.',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.swap_horiz_rounded, color: AppColors.primary, size: 24),
                      tooltip: 'Switch Patient',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              )
            else ...[
              const Text(
                'New Patient Registration',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the new patient details and capture an image of the oral cavity.',
                style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),
            ],
            
            // Name and Age Row
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _buildTextField('Patient Name', 'e.g., John Doe', _nameController),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: _buildTextField('Age', 'e.g., 45', _ageController, keyboardType: TextInputType.number),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Gender Dropdown
            const Text('Gender', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              hint: const Text('Select gender'),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
              onChanged: (val) => setState(() => _gender = val),
            ),
            const SizedBox(height: 24),

            // Smoking Habit Radio Buttons
            const Text('Smoking Habit (Mandatory)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: _smokingHabit,
              onChanged: (val) {
                if (val != null) setState(() => _smokingHabit = val);
              },
              child: Row(
                children: ['Never', 'Former', 'Current'].map((habit) => Expanded(
                  child: Row(
                    children: [
                      Radio<String>(
                        value: habit,
                        activeColor: AppColors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      Flexible(child: Text(habit, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // Drinking Habit Radio Buttons
            const Text('Drinking Habit (Mandatory)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: _drinkingHabit,
              onChanged: (val) {
                if (val != null) setState(() => _drinkingHabit = val);
              },
              child: Row(
                children: ['Never', 'Social', 'Heavy'].map((habit) => Expanded(
                  child: Row(
                    children: [
                      Radio<String>(
                        value: habit,
                        activeColor: AppColors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      Flexible(child: Text(habit, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                )).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // Symptoms
            _buildTextField('Current Symptoms (Optional)', 'e.g., mouth pain, lesion, difficulty swallowing', _symptomsController, maxLines: 4),
            const SizedBox(height: 32),

            // Image Picker
            const Text('Oral Cavity Image', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _showImagePickerOptions,
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2),
                ),
                child: _image != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: kIsWeb 
                            ? Image.network(_image!.path, fit: BoxFit.cover)
                            : Image.file(File(_image!.path), fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt, size: 48, color: AppColors.primary.withValues(alpha: 0.5)),
                          const SizedBox(height: 8),
                          const Text('Tap to capture or upload image', style: TextStyle(color: AppColors.textSecondary)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 32),
            CustomButton(
              text: 'Start AI Analysis',
              isLoading: _isAnalyzing,
              onPressed: _analyze,
            ),
          ],
        ),
      ),
    );
  }
}
