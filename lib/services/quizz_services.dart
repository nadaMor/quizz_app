import 'package:cloud_firestore/cloud_firestore.dart';
import 'session_service.dart';

/// Service for managing quizzes in the application
class QuizService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SessionService _sessionService = SessionService();

  /// Create a new quiz
  /// Returns the ID of the created quiz
  Future<String> createQuiz(String adminId, String title) async {
    try {
      // First, verify the admin exists
      final adminDoc = await _firestore.doc('administrateurs/$adminId').get();

      if (!adminDoc.exists) {
        throw Exception('Admin not found');
      }

      // Create the quiz document
      final quizRef = await _firestore.collection('quizzes').add({
        'idAdmin': '/administrateurs/$adminId',
        'titre': title
      });

      // Create a session for this quiz
      final sessionCode = SessionService.generateSessionCode();
      await _firestore.collection('sessions').add({
        'code': sessionCode,
        'etatQuestion': '',
        'questionActiveId': null,
        'quizId': '/quizzes/${quizRef.id}'
      });

      return quizRef.id;
    } catch (error) {
      print('Error creating quiz: $error');
      throw error;
    }
  }

  /// Add a question to an existing quiz
  /// Returns the ID of the created question
  Future<String> addQuestion(String quizId, String questionText, int timeLimit) async {
    try {
      // Create the question document
      final questionRef = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .add({
        'question': questionText,
        'temps': timeLimit
      });
      
      return questionRef.id;
    } catch (error) {
      print('Error adding question: $error');
      throw error;
    }
  }

  /// Add a possible response to a question
  /// Returns the ID of the created response
  Future<String> addResponse(String quizId, String questionId, String responseText, bool isCorrect) async {
    try {
      // Create the response document
      final responseRef = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(questionId)
          .collection('reponses')
          .add({
        'reponse': responseText,
        'estCorrecte': isCorrect,
        'votes': 0
      });
      
      return responseRef.id;
    } catch (error) {
      print('Error adding response: $error');
      throw error;
    }
  }

  /// Get all questions for a quiz
  /// Returns array of question objects with their responses
  Future<List<Map<String, dynamic>>> getQuestions(String quizId) async {
    try {
      final questionsSnapshot = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .get();
      
      final questions = <Map<String, dynamic>>[];
      
      for (final question in questionsSnapshot.docs) {
        final questionData = question.data();
        
        // Get responses for this question
        final responsesSnapshot = await _firestore
            .collection('quizzes')
            .doc(quizId)
            .collection('questions')
            .doc(question.id)
            .collection('reponses')
            .get();
        
        final responses = responsesSnapshot.docs.map((response) => {
          'id': response.id,
          ...response.data()
        }).toList();
        
        questions.add({
          'id': question.id,
          ...questionData,
          'responses': responses
        });
      }
      
      return questions;
    } catch (error) {
      print('Error getting questions: $error');
      throw error;
    }
  }

  /// Create a leaderboard for a quiz
  /// Returns the ID of the created leaderboard entry
  Future<String> createLeaderboardEntry(String quizId, int position) async {
    try {
      final leaderboardRef = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('leaderBoards')
          .add({
        'num': position
      });
      
      return leaderboardRef.id;
    } catch (error) {
      print('Error creating leaderboard entry: $error');
      throw error;
    }
  }

  /// Get quiz by ID
  /// Returns quiz data
  Future<Map<String, dynamic>> getQuizById(String quizId) async {
    try {
      final quizDoc = await _firestore.collection('quizzes').doc(quizId).get();
      
      if (!quizDoc.exists) {
        throw Exception('Quiz not found');
      }
      
      return {
        'id': quizDoc.id,
        ...quizDoc.data()!
      };
    } catch (error) {
      print('Error getting quiz: $error');
      throw error;
    }
  }

  /// Get all quizzes for an admin
  /// Returns array of quiz objects
  Future<List<Map<String, dynamic>>> getQuizzesByAdmin(String adminId) async {
    try {
      final adminPath = '/administrateurs/$adminId';
      final quizzesQuery = await _firestore
          .collection('quizzes')
          .where('idAdmin', isEqualTo: adminPath)
          .get();
      
      return quizzesQuery.docs.map((quiz) => {
        'id': quiz.id,
        ...quiz.data()
      }).toList();
    } catch (error) {
      print('Error getting quizzes by admin: $error');
      throw error;
    }
  }
}