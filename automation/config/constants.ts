export const CONSTANTS = {
  APP_PACKAGE: 'com.example.oral_cancer_screening',
  APP_ACTIVITY: 'com.example.oral_cancer_screening.MainActivity',
  DEFAULT_TIMEOUT_MS: 15000,
  POLL_INTERVAL_MS: 500,
  RETRY_COUNT: 2,
  PASS_THRESHOLD_PERCENT: 95.0,
  DEVICE_NAME: process.env.DEVICE_NAME || 'Android_Emulator',
  PLATFORM_VERSION: process.env.PLATFORM_VERSION || '14.0',
  APPIUM_HOST: process.env.APPIUM_HOST || '127.0.0.1',
  APPIUM_PORT: parseInt(process.env.APPIUM_PORT || '4723', 10),
  APK_PATH: process.env.APK_PATH || '../../build/app/outputs/flutter-apk/app-debug.apk',
};
