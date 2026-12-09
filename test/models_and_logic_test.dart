import 'package:flutter_test/flutter_test.dart';
import 'package:oral_cancer_screening/models/user_model.dart';
import 'package:oral_cancer_screening/models/screening_model.dart';

void main() {
  group('UserModel Tests', () {
    test('UserModel converts to and from JSON correctly', () {
      final user = UserModel(
        id: 'user_123',
        email: 'test@example.com',
        name: 'Dr. John Doe',
        phone: '+919876543210',
        profileImage: 'base64_sample_image',
      );

      final json = user.toJson();
      expect(json['id'], 'user_123');
      expect(json['email'], 'test@example.com');
      expect(json['name'], 'Dr. John Doe');
      expect(json['phone'], '+919876543210');
      expect(json['profileImage'], 'base64_sample_image');

      final fromJsonUser = UserModel.fromJson(json);
      expect(fromJsonUser.id, 'user_123');
      expect(fromJsonUser.email, 'test@example.com');
      expect(fromJsonUser.name, 'Dr. John Doe');
      expect(fromJsonUser.phone, '+919876543210');
      expect(fromJsonUser.profileImage, 'base64_sample_image');
    });
  });

  group('ScreeningModel Tests', () {
    test('ScreeningModel converts to and from JSON correctly', () {
      final patient = PatientDetails(
        name: 'Alice Smith',
        age: 34,
        gender: 'Female',
        smokingHabit: 'Never',
        drinkingHabit: 'Social',
        symptoms: 'Mild irritation on cheek',
      );

      final screening = ScreeningModel(
        id: 'screen_001',
        imagePath: 'data:image/jpeg;base64,...',
        riskLevel: 'Low',
        confidence: 96.5,
        conditionDetails: 'Benign tissue appearance.',
        aiRecommendations: ['Routine 6-month checkup', 'Maintain good oral hygiene'],
        date: DateTime(2026, 11, 17, 10, 30),
        patientDetails: patient,
      );

      final json = screening.toJson();
      expect(json['id'], 'screen_001');
      expect(json['riskLevel'], 'Low');
      expect(json['confidence'], 96.5);
      expect(json['patientDetails']['name'], 'Alice Smith');
      expect(json['aiRecommendations'].length, 2);

      final fromJson = ScreeningModel.fromJson(json);
      expect(fromJson.id, 'screen_001');
      expect(fromJson.riskLevel, 'Low');
      expect(fromJson.confidence, 96.5);
      expect(fromJson.patientDetails.name, 'Alice Smith');
      expect(fromJson.patientDetails.age, 34);
      expect(fromJson.aiRecommendations.first, 'Routine 6-month checkup');
    });

    test('PatientDetails converts to and from JSON correctly', () {
      final patient = PatientDetails(
        name: 'Bob Johnson',
        age: 52,
        gender: 'Male',
        smokingHabit: 'Current',
        drinkingHabit: 'Heavy',
        symptoms: 'Non-healing ulcer on tongue',
      );

      final json = patient.toJson();
      expect(json['name'], 'Bob Johnson');
      expect(json['age'], 52);
      expect(json['gender'], 'Male');
      expect(json['smokingHabit'], 'Current');
      expect(json['drinkingHabit'], 'Heavy');
      expect(json['symptoms'], 'Non-healing ulcer on tongue');

      final fromJson = PatientDetails.fromJson(json);
      expect(fromJson.name, 'Bob Johnson');
      expect(fromJson.age, 52);
      expect(fromJson.smokingHabit, 'Current');
      expect(fromJson.drinkingHabit, 'Heavy');
    });
  });

  group('PatientPortfolio Grouping & Sorting Tests', () {
    test('Groups screenings by patient name and sorts screenings newest to oldest', () {
      final screenings = [
        ScreeningModel(
          id: 's1',
          date: DateTime(2026, 10, 1, 9, 0),
          imagePath: '',
          riskLevel: 'Low',
          conditionDetails: 'Oldest scan',
          confidence: 80.0,
          aiRecommendations: [],
          patientDetails: PatientDetails(
            name: 'harish',
            age: 30,
            gender: 'Male',
            smokingHabit: 'Never',
            drinkingHabit: 'Never',
            symptoms: 'Checkup 1',
          ),
        ),
        ScreeningModel(
          id: 's2',
          date: DateTime(2026, 12, 5, 14, 30),
          imagePath: '',
          riskLevel: 'High',
          conditionDetails: 'Newest scan',
          confidence: 95.0,
          aiRecommendations: [],
          patientDetails: PatientDetails(
            name: ' Harish ',
            age: 31,
            gender: 'Male',
            smokingHabit: 'Former',
            drinkingHabit: 'Never',
            symptoms: 'Checkup 3',
          ),
        ),
        ScreeningModel(
          id: 's3',
          date: DateTime(2026, 11, 15, 11, 0),
          imagePath: '',
          riskLevel: 'Medium',
          conditionDetails: 'Middle scan',
          confidence: 88.0,
          aiRecommendations: [],
          patientDetails: PatientDetails(
            name: 'Harish',
            age: 30,
            gender: 'Male',
            smokingHabit: 'Never',
            drinkingHabit: 'Never',
            symptoms: 'Checkup 2',
          ),
        ),
        ScreeningModel(
          id: 's4',
          date: DateTime(2026, 11, 20, 16, 0),
          imagePath: '',
          riskLevel: 'Low',
          conditionDetails: 'Anita scan',
          confidence: 92.0,
          aiRecommendations: [],
          patientDetails: PatientDetails(
            name: 'Anita',
            age: 28,
            gender: 'Female',
            smokingHabit: 'Never',
            drinkingHabit: 'Never',
            symptoms: 'Routine',
          ),
        ),
      ];

      final portfolios = PatientPortfolio.groupByPatient(screenings);
      expect(portfolios.length, 2);

      // Portfolio with most recent screening comes first (Harish: Dec 5 > Anita: Nov 20)
      final harishPortfolio = portfolios.first;
      expect(harishPortfolio.name, 'Harish');
      expect(harishPortfolio.totalScreenings, 3);
      expect(harishPortfolio.age, 31); // Derived from newest screening
      expect(harishPortfolio.latestRiskLevel, 'High');
      expect(harishPortfolio.countByRisk('High'), 1);
      expect(harishPortfolio.countByRisk('Medium'), 1);
      expect(harishPortfolio.countByRisk('Low'), 1);

      // Screenings inside portfolio ordered strictly newest to oldest
      expect(harishPortfolio.screenings.map((s) => s.id).toList(), ['s2', 's3', 's1']);

      final existing = harishPortfolio.toExistingPatient();
      expect(existing.name, 'Harish');
      expect(existing.totalScreenings, 3);
      expect(existing.lastRiskLevel, 'High');
    });
  });
}
