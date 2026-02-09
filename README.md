# QuickMaster: Online Quiz & Exam System

QuickMaster is a comprehensive, modern application designed for educational institutions to manage quizzes and exams efficiently. It provides a seamless experience for administrators, teachers, and students, featuring a robust backend and a premium, responsive mobile app.

## 🌐 Live Deployment

- **Backend API**: https://quiz-app-backend-4vph.onrender.com
- **Database**: MongoDB Atlas (Cloud)
- **Mobile App**: Flutter (Android/iOS/Web)

## 🚀 Key Features

### 👨‍🏫 For Teachers
- **Advanced Quiz Creation**: Build quizzes with multiple question types:
  - Multiple Choice (MCQ)
  - Multiple Selection (MSQ)
  - True/False
  - Short Answer (Manual Grading)
- **Multi-Class Assignment**: Assign a single quiz to multiple classes simultaneously using a modern, searchable dropdown.
- **Live Monitoring Board**: Track student progress in real-time as they take the exam.
- **Automated & Manual Grading**: Get instant results for objective questions and a dedicated board for grading short answers.
- **Timer & Room Codes**: Control exam access with unique 6-digit room codes and configurable timers.

### 🛡️ For Administrators
- **User Management**: Complete CRUD for Teachers and Students with status controls (Active/Deactivated).
- **Academic Organization**: Manage Classes and Subjects.
- **System Reports**: View analytics and performance reports across the entire system.


### 🎓 For Students
- **Interactive Exam Interface**: A clean, distraction-free environment for taking exams.
- **Instant Feedback**: View scores and correct answers immediately after submission (if enabled).


## 🛠️ Tech Stack

- **Mobile App**: Flutter, Riverpod (State Management), Dio (HTTP Client)
- **Backend**: Node.js, Express.js, RESTful API
- **Database**: MongoDB Atlas (Cloud)
- **Hosting**: Render.com (Backend), Firebase/Netlify (Frontend)

## ⚙️ Quick Start

### 🎯 Deploy Your Own Instance

#### Backend (Already Deployed)
Your backend is live at: https://quiz-app-backend-4vph.onrender.com

To deploy your own:
```bash
cd node-backend
# See DEPLOYMENT_GUIDE.md for detailed instructions
```

#### Mobile App

**Option 1: Web (Fastest)**
```bash
cd mobile_app
flutter build web --release

# Deploy to Netlify (drag & drop build/web folder)
# Or Firebase: firebase deploy
```

**Option 2: Android APK**
```bash
cd mobile_app
flutter build apk --release
# Share: build/app/outputs/flutter-apk/app-release.apk
```

**Option 3: App Stores**
```bash
# Android: flutter build appbundle --release
# iOS: flutter build ios --release
# See mobile_app/FLUTTER_DEPLOYMENT.md for details
```

### 🧪 Test Locally

**Backend:**
```bash
cd node-backend
npm install
npm run dev
```

**Flutter App:**
```bash
cd mobile_app
flutter pub get
flutter run
```

## 📚 Documentation

- **Backend Deployment**: [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)
- **Flutter Deployment**: [mobile_app/FLUTTER_DEPLOYMENT.md](mobile_app/FLUTTER_DEPLOYMENT.md)
- **API Documentation**: Check backend routes in `node-backend/src/routes/`

## 🔧 Configuration

### Backend Environment Variables
```env
MONGODB_URI=your_mongodb_connection_string
JWT_SECRET=your_secret_key
PORT=5000
NODE_ENV=production
```

### Flutter API Configuration
Edit `mobile_app/lib/core/network/api_service.dart`:
```dart
static String get baseUrl {
  return 'https://your-backend-url.com/api';
}
```

## 🎨 UI/UX Features
- **Modern Flutter UI**: Material Design with custom theming
- **Dark Mode Support**: Fully responsive design
- **Cross-Platform**: Works on Android, iOS, and Web
- **Smooth Animations**: Premium user experience
- **Offline Support**: Local data caching with SharedPreferences

## 👥 Development Team

1.  **Amal Abdulkadir Osman** (ID: C1220666)
2.  **Fardowsa Mohamed Ali** (ID: C1220667)
3.  **Yasir Ali Mohamud** (ID: C1220971)
4.  **Sihaam Ali Ahmed** (ID: C1220661)

