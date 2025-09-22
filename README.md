# Gemini AI Chat Bot - Flutter Application

A modern Flutter chat application integrated with Google's Gemini AI (gemini-2.0-flash model) featuring intelligent conversation management, token optimization, and persistent chat history.

## Table of Contents

- [Features](#features)
- [System Requirements](#system-requirements)
- [Setup Instructions](#setup-instructions)
- [Environment Configuration](#environment-configuration)
- [Installation & Running](#installation--running)
- [Testing](#testing)
- [Project Architecture](#project-architecture)
- [API Integration](#api-integration)
- [Troubleshooting](#troubleshooting)
- [Building for Production](#building-for-production)

## Features

- 🤖 **Real-time AI Conversations**: Seamless chat with Google's Gemini 2.0 Flash model
- 💾 **Conversation Management**: Persistent chat history with automatic saving/loading
- 🧠 **Intelligent Token Management**: Automatic conversation summarization and context optimization
- 📱 **Modern UI/UX**: Material Design 3 with dark theme support
- 🔄 **Error Handling**: Comprehensive error management with user-friendly notifications  
- 📊 **Token Usage Monitoring**: Real-time token consumption tracking and efficiency metrics
- 🗂️ **Conversation Sidebar**: Easy navigation between multiple chat sessions
- ✨ **Markdown Support**: Rich text formatting for AI responses
- 📋 **Copy to Clipboard**: Easy copying of AI responses
- 🔗 **Link Handling**: Automatic detection and handling of URLs in messages

## System Requirements

### Operating System
- **Windows**: Windows 10 (64-bit) or later
- **macOS**: macOS 10.15 (Catalina) or later
- **Linux**: Ubuntu 18.04 LTS or later, Debian 10 or later

### Development Environment
- **Flutter SDK**: Version 3.10.0 or higher
- **Dart SDK**: Version 3.0.0 or higher (included with Flutter)
- **Android Studio**: Latest stable version (for Android development)
- **Xcode**: Version 14.0 or later (for iOS development, macOS only)
- **VS Code**: Latest version (alternative IDE)

### Hardware Requirements
- **RAM**: Minimum 8GB, recommended 16GB
- **Storage**: At least 5GB free space for Flutter SDK and dependencies
- **Internet**: Active internet connection for API calls and package downloads

### Additional Requirements
- **Google AI API Key**: Required for Gemini AI integration
- **Android**: Android SDK API level 21 (Android 5.0) or higher for deployment
- **iOS**: iOS 11.0 or higher for deployment

## Setup Instructions

### 1. Install Flutter SDK

#### Windows
```bash
# Download Flutter SDK from https://flutter.dev/docs/get-started/install/windows
# Extract to C:\flutter
# Add C:\flutter\bin to your PATH environment variable
```

#### macOS
```bash
# Using Homebrew (recommended)
brew install flutter

# Or download from https://flutter.dev/docs/get-started/install/macos
```

#### Linux
```bash
# Download Flutter SDK from https://flutter.dev/docs/get-started/install/linux
sudo snap install flutter --classic
```

### 2. Verify Flutter Installation
```bash
flutter doctor
```
Resolve any issues reported by `flutter doctor` before proceeding.

### 3. Clone the Repository
```bash
git clone <repository-url>
cd chat_bot
```

### 4. Install Dependencies
```bash
flutter pub get
```

### 5. Generate Required Files
```bash
# Generate JSON serialization files
flutter packages pub run build_runner build
```

## Environment Configuration

### 1. Create Environment File
Create a `.env` file in the project root:
```bash
touch .env
```

### 2. Add Gemini API Key
Add your Gemini API key to the `.env` file:
```env
GEMINI_API_KEY=your_actual_api_key_here
```

### 3. Get Gemini API Key
1. Visit [Google AI Studio](https://makersuite.google.com/app/apikey)
2. Sign in with your Google account
3. Click "Create API Key"
4. Copy the generated key to your `.env` file

**Important**: Never commit your `.env` file to version control. It's already included in `.gitignore`.

## Installation & Running

### 1. Run on Connected Device/Emulator
```bash
# List available devices
flutter devices

# Run on default device
flutter run

# Run on specific device
flutter run -d <device-id>
```

### 2. Run in Debug Mode
```bash
flutter run --debug
```

### 3. Run in Profile Mode (Performance Testing)
```bash
flutter run --profile
```

### 4. Run in Release Mode
```bash
flutter run --release
```

### 5. Hot Reload
While the app is running in debug mode, you can use:
- `r` - Hot reload
- `R` - Hot restart
- `q` - Quit

## Testing

### 1. Run Unit Tests
```bash
flutter test
```

### 2. Run Integration Tests (if available)
```bash
flutter test integration_test/
```

### 3. Test Specific Features

#### Chat Functionality
1. Launch the app
2. Enter a test message in the chat input
3. Verify AI response is received and displayed
4. Test error handling by disconnecting internet

#### Conversation Management
1. Start multiple conversations
2. Switch between conversations using the sidebar
3. Verify conversations are saved and loaded correctly
4. Test conversation deletion

#### Token Management
1. Start a long conversation (20+ messages)
2. Observe token usage indicators
3. Verify conversation summarization occurs automatically
4. Check efficiency metrics in token usage widget

### 4. Platform-Specific Testing

#### Android Testing
```bash
# Run on Android emulator
flutter run -d android

# Build and test APK
flutter build apk --debug
```

#### iOS Testing (macOS only)
```bash
# Run on iOS simulator
flutter run -d ios

# Build and test iOS app
flutter build ios --debug
```

### 5. Performance Testing
```bash
# Run with performance profiling
flutter run --profile
```

Use Flutter DevTools to monitor performance metrics.

## Project Architecture

### Directory Structure
```
lib/
├── main.dart                   # App entry point
├── models/                     # Data models
│   ├── conversation.dart       # Conversation model
│   ├── message.dart           # Message model
│   └── *.g.dart              # Generated files
├── providers/                  # State management
│   └── chat_provider.dart     # Main app state
├── screens/                    # UI screens
│   ├── chat_screen.dart       # Main chat interface
│   └── conversation_history_screen.dart
├── services/                   # Business logic
│   ├── gemini_service.dart    # API integration
│   ├── token_manager.dart     # Token optimization
│   ├── conversation_storage.dart # Data persistence
│   └── storage_helper.dart    # Storage utilities
├── widgets/                    # Reusable UI components
│   ├── chat_input.dart        # Message input widget
│   ├── message_bubble.dart    # Message display
│   ├── conversation_sidebar.dart # Navigation sidebar
│   ├── token_usage_widget.dart # Token monitoring
│   └── error_widget.dart      # Error display
└── theme/
    └── app_theme.dart         # App theming
```

### Key Components

#### State Management
- **Provider Pattern**: Used for reactive state management
- **ChatProvider**: Main provider managing conversation state
- **Real-time Updates**: Automatic UI updates on state changes

#### API Integration
- **GeminiService**: Handles all Gemini API communication
- **Error Handling**: Comprehensive error management with user-friendly messages
- **Request Optimization**: Intelligent conversation context management

#### Data Persistence
- **SharedPreferences**: Local storage for conversation history
- **JSON Serialization**: Automatic serialization/deserialization
- **Error Recovery**: Graceful handling of storage errors

## API Integration

### Gemini API Configuration
```dart
// Configuration in lib/services/gemini_service.dart
static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';
static const String _model = 'gemini-2.0-flash';

// Generation settings
'generationConfig': {
  'temperature': 0.7,        // Creativity level
  'topK': 40,               // Token sampling
  'topP': 0.95,             // Nucleus sampling
  'maxOutputTokens': 8192,   // Max response length
}
```

### Safety Settings
The app includes safety filters for:
- Harassment prevention
- Hate speech blocking
- Sexually explicit content filtering
- Dangerous content detection

### Token Management
- **Smart Context**: Automatic conversation summarization for long chats
- **Efficiency Monitoring**: Real-time token usage tracking
- **Cost Optimization**: Intelligent history trimming

## Troubleshooting

### Common Issues

#### 1. "GEMINI_API_KEY not found" Error
**Solution**: Ensure `.env` file exists with valid API key
```bash
# Check if .env file exists
ls -la .env

# Verify content
cat .env
```

#### 2. Build Runner Issues
**Solution**: Clean and regenerate files
```bash
flutter packages pub run build_runner clean
flutter packages pub run build_runner build --delete-conflicting-outputs
```

#### 3. iOS Simulator Issues
**Solution**: Reset simulator and restart
```bash
# Reset iOS simulator
xcrun simctl erase all
flutter clean
flutter pub get
flutter run
```

#### 4. Android Build Issues
**Solution**: Clean project and rebuild
```bash
flutter clean
cd android
./gradlew clean
cd ..
flutter pub get
flutter run
```

#### 5. SharedPreferences Errors
**Issue**: Storage errors on iOS simulator
**Solution**: This is a known iOS simulator issue. Use physical device or ignore for development.

#### 6. API Rate Limiting
**Issue**: "Quota exceeded" errors
**Solution**: 
- Check your API quota in Google AI Studio
- Implement request throttling if needed
- Consider upgrading API plan

### Debugging Tips

#### Enable Verbose Logging
```bash
flutter run --verbose
```

#### Use Flutter Inspector
```bash
flutter run --debug
# Then open DevTools in browser
```

#### Check API Connectivity
Test your API key manually:
```bash
curl -X POST \
  'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=YOUR_API_KEY' \
  -H 'Content-Type: application/json' \
  -d '{"contents":[{"parts":[{"text":"Hello"}]}]}'
```

## Building for Production

### Android APK
```bash
# Build release APK
flutter build apk --release

# Build App Bundle (recommended for Play Store)
flutter build appbundle --release
```

### iOS App
```bash
# Build for iOS (macOS only)
flutter build ios --release

# Build for App Store
flutter build ipa
```

### Web (if supported)
```bash
flutter build web --release
```

### Performance Optimization
- **Code Obfuscation**: Use `--obfuscate` flag for production builds
- **Tree Shaking**: Automatic removal of unused code
- **Asset Optimization**: Compress images and assets

### Pre-deployment Checklist
- [ ] Test on multiple devices/screen sizes
- [ ] Verify API key is properly secured
- [ ] Test offline functionality
- [ ] Check memory usage and performance
- [ ] Validate conversation persistence
- [ ] Test error handling scenarios
- [ ] Verify all features work in release mode

---

## Support

For issues and questions:
- Check this README for common solutions
- Review Flutter documentation: https://flutter.dev/docs
- Consult Gemini AI documentation: https://ai.google.dev/docs

**Note**: This application requires an active internet connection and a valid Gemini API key to function properly.