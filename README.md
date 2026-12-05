# 🌱 Namaa | نماء

**Small Actions Make a Big Difference.**

## About Namaa

Namaa is a mobile application designed to promote environmental sustainability by transforming household waste into useful and creative DIY projects.

The application recommends suitable projects based on the types and quantities of materials users already have. It encourages recycling, reuse, and arts and crafts while promoting environmental awareness and supporting Saudi Vision 2030 sustainability goals.

## Features

- **Material Matcher:** Recommend suitable projects based on available materials and quantities.
- **Project Exploration:** Browse recycling, reuse, and arts and crafts projects.
- **Project Details:** View required materials, estimated completion time, step-by-step instructions, and YouTube tutorials.
- **My Projects:** Manage in-progress, completed, and favorite projects.
- **Green Points:** Earn points by completing projects and track progress through the Green Progress Bar.
- **Environmental Impact:** Explore the environmental harms of waste materials, the benefits of reusing them, and sourced environmental statistics.
- **Local Storage:** Store and retrieve application data using SQLite.

## Project Structure

```
Namaa/
├── android/
├── assets/
│   ├── fonts/
│   └── images/
├── lib/
│   ├── database/
│   │   └── database_helper.dart
│   ├── models/
│   │   ├── material.dart
│   │   ├── project_material.dart
│   │   ├── project_step.dart
│   │   ├── recycling_project.dart
│   │   └── user_project.dart
│   ├── screens/
│   │   ├── home_screen.dart
│   │   ├── material_matcher_screen.dart
│   │   ├── projects_screen.dart
│   │   ├── project_details_screen.dart
│   │   ├── my_projects_screen.dart
│   │   └── environmental_impact_screen.dart
│   ├── services/
│   │   ├── material_matcher.dart
│   │   ├── green_points_calculator.dart
│   │   └── environmental_impact_service.dart
│   ├── theme/
│   │   └── app_theme.dart
│   └── main.dart
├── test/
├── pubspec.yaml
└── README.md
```

## Getting Started

### Prerequisites

- Flutter SDK
- Android SDK
- Visual Studio Code or Android Studio
- Android emulator or physical Android device
- Git

### Installation and Running

1. Clone the repository:

```bash
git clone https://github.com/wesam-sanb0/Namaa.git
```

2. Navigate to the project directory:

```bash
cd Namaa
```

3. Install the required dependencies:

```bash
flutter pub get
```

4. Start an Android emulator or connect an Android device.

5. Run the application:

```bash
flutter run
```

## Team Members

- &#x20;Wesam Sanbo&#x20;
- Fatimah&#x20;
- &#x20;Joud&#x20;
- Dunya&#x20;
- &#x20;Mariyyah Lajami&#x20;
- Joud Salham

**Imam Abdulrahman Bin Faisal University**

College of Computer Science and Information Technology

CS 526 — Mobile Application Programming

