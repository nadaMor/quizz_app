import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class QuizService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get quizzes for the current admin
  Future<List<Map<String, dynamic>>> getQuizzesForCurrentAdmin() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return [];

    print("Current User UID: ${currentUser.uid}");

    final adminDocRef = _firestore.doc('administrateurs/${currentUser.uid}');
    final querySnapshot = await _firestore
        .collection('quizzes')
        .where('idAdmin', isEqualTo: adminDocRef)
        .get();

    print("Query Snapshot: $querySnapshot");

    List<Map<String, dynamic>> quizzes = [];

    for (var doc in querySnapshot.docs) {
      final quizData = doc.data();
      quizData['id'] = doc.id;
      print("Quiz ID: ${quizData['id']}");

      final questionsSnapshot = await doc.reference.collection('questions').get();
      quizData['questions'] = questionsSnapshot.docs.map((qDoc) => {
        'question': qDoc['question'],
        'temps': qDoc['temps'],
        'reponses': [], // we'll fill it later if needed
      }).toList();

      print("Quiz Questions: ${quizData['questions']}");

      quizzes.add(quizData);
    }

    return quizzes;
  }

  Future<List<Map<String, dynamic>>> getQuestions(String quizId) async {
  final questionsSnapshot = await FirebaseFirestore.instance
      .collection('quizzes')
      .doc(quizId)
      .collection('questions')
      .get();

  List<Map<String, dynamic>> questions = [];

  for (var questionDoc in questionsSnapshot.docs) {
    final questionData = questionDoc.data();
    final responsesSnapshot = await questionDoc.reference.collection('reponses').get();
    
    List<String> options = [];
    List<bool> correctOptions = [];
    
    for (var responseDoc in responsesSnapshot.docs) {
      final responseData = responseDoc.data();
      options.add(responseData['reponse'] as String);
      correctOptions.add(responseData['estCorrecte'] as bool);
    }

    questions.add({
      'id': questionDoc.id,
      'question': questionData['question'],
      'temps': questionData['temps'],
      'options': options,
      'correctOption': correctOptions,
    });
  }

  return questions;
}

  // Create a new quiz
  Future<String?> createNewQuiz(String adminUid) async {
    try {
      DocumentReference adminRef = _firestore.collection('administrateurs').doc(adminUid);
      DocumentReference quizRef = await _firestore.collection('quizzes').add({
        'titre': 'New Quizz',
        'idAdmin': adminRef,
      });
      return quizRef.id;
    } catch (e) {
      print('Error creating quiz: $e');
      return null;
    }
  }


  // Add a new question to a quiz
  Future<void> addQuestion(String quizId) async {
    try {
      final newQuestion = {
        'question': 'New Question',
        'temps': 30,
      };

      DocumentReference questionRef = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .add(newQuestion);

      await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(questionRef.id)
          .collection('reponses')
          .add({
        'estCorrecte': false,
        'reponse': '',
      });
    } catch (e) {
      print('Error adding question: $e');
    }
  }

  
}
