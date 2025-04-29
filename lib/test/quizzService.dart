import 'package:cloud_firestore/cloud_firestore.dart';

/// Service for managing quizzes in the application
class QuizService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

  // Add these methods to your existing QuizService class

/// Update a question text and time limit
Future<void> updateQuestion(String quizId, String questionId, String questionText, int timeLimit) async {
  try {
    await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('questions')
        .doc(questionId)
        .update({
      'question': questionText,
      'temps': timeLimit
    });
  } catch (error) {
    print('Error updating question: $error');
    throw error;
  }
}

/// Update a response text and correct status
Future<void> updateResponse(String quizId, String questionId, String responseId, String responseText, bool isCorrect) async {
  try {
    await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('questions')
        .doc(questionId)
        .collection('reponses')
        .doc(responseId)
        .update({
      'reponse': responseText,
      'estCorrecte': isCorrect,
    });
  } catch (error) {
    print('Error updating response: $error');
    throw error;
  }
}

/// Delete a response
Future<void> deleteResponse(String quizId, String questionId, String responseId) async {
  try {
    await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('questions')
        .doc(questionId)
        .collection('reponses')
        .doc(responseId)
        .delete();
  } catch (error) {
    print('Error deleting response: $error');
    throw error;
  }
}

/// Delete a question and all its responses
Future<void> deleteQuestion(String quizId, String questionId) async {
  try {
    // First, get all responses for this question
    final responsesSnapshot = await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('questions')
        .doc(questionId)
        .collection('reponses')
        .get();
    
    // Delete each response
    final batch = _firestore.batch();
    for (final response in responsesSnapshot.docs) {
      batch.delete(response.reference);
    }
    
    // Delete the question
    batch.delete(_firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('questions')
        .doc(questionId));
        
    // Commit the batch delete
    await batch.commit();
  } catch (error) {
    print('Error deleting question: $error');
    throw error;
  }
}

/// Delete an entire quiz and all its contents
Future<void> deleteQuiz(String quizId) async {
  try {
    // First get all questions
    final questionsSnapshot = await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('questions')
        .get();
    
    // Delete each question (which will also delete their responses)
    for (final question in questionsSnapshot.docs) {
      await deleteQuestion(quizId, question.id);
    }
    
    // Delete the quiz document itself
    await _firestore.collection('quizzes').doc(quizId).delete();
  } catch (error) {
    print('Error deleting quiz: $error');
    throw error;
  }
}

/// Update quiz title
Future<void> updateQuizTitle(String quizId, String newTitle) async {
  try {
    await _firestore
        .collection('quizzes')
        .doc(quizId)
        .update({
      'titre': newTitle
    });
  } catch (error) {
    print('Error updating quiz title: $error');
    throw error;
  }
}

/// Save session leaderboard to quiz history
Future<void> saveSessionLeaderboard(String quizId, String sessionId, List<Map<String, dynamic>> leaderboard) async {
  try {
    await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('sessionHistory')
        .doc(sessionId)
        .set({
      'leaderboard': leaderboard,
      'timestamp': FieldValue.serverTimestamp(),
    });
  } catch (error) {
    print('Error saving session leaderboard: $error');
    throw error;
  }
}

/// Get all historical leaderboards for a quiz
Future<List<Map<String, dynamic>>> getQuizLeaderboardHistory(String quizId) async {
  try {
    final historicalSessions = await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('sessionHistory')
        .orderBy('timestamp', descending: true)
        .get();
    
    return historicalSessions.docs.map((doc) => {
      'sessionId': doc.id,
      'timestamp': doc.data()['timestamp'],
      'leaderboard': doc.data()['leaderboard'],
    }).toList();
  } catch (error) {
    print('Error getting quiz leaderboard history: $error');
    throw error;
  }
}
}