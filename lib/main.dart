import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:quizz_app/firebase_options.dart';
import 'package:quizz_app/pages/firstPage.dart';
import 'package:quizz_app/pages/home.dart';
import 'package:quizz_app/pages/login.dart';
import 'package:quizz_app/pages/participant_pages/participantJoinScreen.dart';

Future<void> main() async{
  WidgetsFlutterBinding.ensureInitialized();

  //to connect our DB services
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      //home: Login()
      home: ParticipantJoinScreen()
    );
  }
}
