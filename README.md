# OraScan

This is the complete source repository for **OraScan** — an Oral Cancer & Pre-Cancer Screening Platform for **Android Mobile** and **Web**.

The live web application is available at [https://harish-r17.github.io/PDD/](https://harish-r17.github.io/PDD/).

---

## Running the code

### 1. Mobile & Web Application (Flutter)

Install dependencies:
```bash
flutter pub get
```

Run on connected Android device, emulator, or Chrome Web:
```bash
flutter run --dart-define=GEMINI_API_KEY=<YOUR_API_KEY>
```

Build production bundles:
```bash
flutter build apk --release --dart-define=GEMINI_API_KEY=<YOUR_API_KEY>
flutter build web --release --dart-define=GEMINI_API_KEY=<YOUR_API_KEY>
```

### 2. Automated E2E & Security Test Suites

Run unit tests:
```bash
flutter test
```

Run live Web Selenium E2E suite (`470` test cases):
```bash
cd automation
npm ci
npm run test:selenium
```

---

## Key Features

* **Hybrid Edge + Cloud AI Pipeline:** Sub-100ms offline TensorFlow Lite (`assets/model.tflite`) inference combined with a Multimodal Cloud AI Clinical Reasoning Engine and deterministic offline heuristic fallback.
* **Non-Oral Image Guardrail:** Automatically detects and rejects non-oral photographs instead of outputting false diagnoses.
* **Longitudinal Patient Portfolios:** Groups screening visits into searchable **Patient Portfolio Folders** ordered **Newest to Oldest** (`Screening #N` down to `#1`) with **Sort By** controls across History, Portfolios, and Patient Selection.
* **Real-Time Multi-Device Sync:** Powered by Firebase Authentication, Cloud Firestore (`firestore.rules` with tenant isolation & schema validation), and Firebase Storage.
* **Clinical Actionability:** Downloadable screening reports (native share on Mobile, Blob download on Web) and one-tap referral to nearby dental hospitals & clinics.

---

## Technology Stack

* **Frontend:** Flutter & Dart (`Material 3`, `Provider`)
* **Edge AI:** TensorFlow Lite (`tflite_flutter`, `image` 224x224 RGB preprocessing)
* **Backend & Database:** Firebase Auth, Cloud Firestore, Firebase Storage
* **QA & CI/CD:** Selenium WebDriver, Appium (`UiAutomator2`), GitHub Actions, GitHub Pages

---

## Documentation & Reports

* **System Architecture Guide (PDF):** [`OraScan_Final_Review_Guide.pdf`](OraScan_Final_Review_Guide.pdf)
* **E2E Execution Reports:** [`Test Results/`](Test%20Results)
* **Security & Load Test Audits:** [`Vulnerability Test Results/`](Vulnerability%20Test%20Results)
