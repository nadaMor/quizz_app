# Quizz App

A Mentimeter-style live quiz app built with Flutter and Firebase. Administrators create quizzes, and participants join a session with a code.

> This is a work in progress and a learning project. It is not affiliated with Mentimeter.

## Features

**Administrator**

- Sign up and sign in with email and password, with password reset
- View your quizzes and create new ones
- Edit the quiz title, questions, time limits and up to 4 answer options
- Mark the correct answer
- Preview results as a bar, pie or donut chart

**Participant**

- Enter an 8-digit session code and a name (see the known issues below)

## Known limitations

- Joining fails even with a valid code: the session stores `quizId` as a document reference, but the app expects a string.
- The live quiz screen for participants (`/quiz_screen`) does not exist yet.
- The session code is not shown to the administrator. The code in the editor is placeholder text.
- A session is created only when the first question is added to a quiz with no questions.
- Votes and leaderboards are placeholders, and leaderboards are not saved.
- Google sign-in, quiz search and account settings are not implemented.
- Notifications show sample data.
- `test/widget_test.dart` is still the default Flutter counter test and does not match this app.

## Tech stack

- [Flutter](https://flutter.dev/) (Dart 3.6.1 or newer)
- Firebase Authentication and Cloud Firestore
- `fl_chart`, `google_fonts`, `fluttertoast`

## Getting started

### Prerequisites

- Flutter SDK
- A [Firebase](https://console.firebase.google.com/) project
- [Firebase CLI](https://firebase.google.com/docs/cli) and [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup)

### Setup

1. Clone the repository and install the dependencies:

   ```bash
   git clone https://github.com/nadaMor/quizz_app.git
   cd quizz_app
   flutter pub get
   ```

2. In the Firebase console, enable **Email/Password** authentication and create a **Cloud Firestore** database.

3. Connect the app to your own Firebase project:

   ```bash
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

4. Set Firestore security rules for your project. This repository does not include any.

5. Run the app:

   ```bash
   flutter run -d chrome
   ```

## Project structure

```
lib/
├── main.dart
├── firebase_options.dart
├── pages/
│   ├── firstPage.dart        # Role selection
│   ├── login.dart
│   ├── signup.dart
│   ├── home.dart             # Quiz list
│   ├── addQuizz/             # Quiz editor
│   └── participant_pages/    # Join screens
└── services/                 # Authentication, quizzes, sessions
```

## Firestore data model

```
administrateurs/{uid}            nom, email, uid
quizzes/{quizId}                 titre, idAdmin
  questions/{questionId}         question, temps
    reponses/{reponseId}         reponse, estCorrecte
sessions/{sessionId}             code, quizId, etatQuestion, questionActiveId
  participants/{participantId}   nom, score, classement, icone
```
