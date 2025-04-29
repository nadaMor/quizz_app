import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Service for managing quiz sessions
class SessionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generates a random 8-digit code for session
  static String generateSessionCode() {
    // Generate a random 8-digit number
    final random = Random();
    return (10000000 + random.nextInt(90000000)).toString();
  }

  /// Create a new session for a quiz
  /// Returns created session data
  Future<Map<String, dynamic>> createSession(String quizId) async {
    try {
      // Check if quiz exists
      final quizDoc = await _firestore.collection('quizzes').doc(quizId).get();
      
      if (!quizDoc.exists) {
        throw Exception('Quiz not found');
      }
      
      final sessionCode = generateSessionCode();
      
      // Create session document
      final sessionRef = await _firestore.collection('sessions').add({
        'code': sessionCode,
        'etatQuestion': '',
        'questionActiveId': null,
        'quizId': '/quizzes/$quizId'
      });
      
      return {
        'id': sessionRef.id,
        'code': sessionCode,
        'quizId': quizId
      };
    } catch (error) {
      print('Error creating session: $error');
      throw error;
    }
  }

  /// Get session by code
  /// Returns session data or null if not found
  Future<Map<String, dynamic>?> getSessionByCode(String code) async {
    try {
      final sessionQuery = await _firestore
          .collection('sessions')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();
      
      if (sessionQuery.docs.isEmpty) {
        return null;
      }
      
      final sessionDoc = sessionQuery.docs.first;
      
      return {
        'id': sessionDoc.id,
        ...sessionDoc.data()
      };
    } catch (error) {
      print('Error getting session by code: $error');
      throw error;
    }
  }

  /// Start a quiz session with the first question
  Future<void> startQuizSession(String sessionId, [String? questionId]) async {
    try {
      final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
      
      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }
      
      final sessionData = sessionDoc.data()!;
      final quizPath = sessionData['quizId'] as String;
      final quizId = quizPath.split('/')[2]; // Extract ID from path "/quizzes/ID"
      
      // If no question ID provided, get the first question
      if (questionId == null) {
        final questionsSnapshot = await _firestore
            .collection('quizzes')
            .doc(quizId)
            .collection('questions')
            .get();
        
        if (questionsSnapshot.docs.isEmpty) {
          throw Exception('Quiz has no questions');
        }
        
        questionId = questionsSnapshot.docs.first.id;
      }
      
      // Update session with active question
      await _firestore.collection('sessions').doc(sessionId).update({
        'etatQuestion': 'active',
        'questionActiveId': questionId
      });
    } catch (error) {
      print('Error starting quiz session: $error');
      throw error;
    }
  }

  /// Move to the next question in the quiz
  /// Returns ID of the next question or null if at the end
  Future<String?> moveToNextQuestion(String sessionId) async {
    try {
      final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
      
      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }
      
      final sessionData = sessionDoc.data()!;
      final quizPath = sessionData['quizId'] as String;
      final quizId = quizPath.split('/')[2]; // Extract ID from path "/quizzes/ID"
      final currentQuestionId = sessionData['questionActiveId'] as String?;
      
      if (currentQuestionId == null) {
        throw Exception('No active question in this session');
      }
      
      // Get all questions for this quiz
      final questionsSnapshot = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .get();
      
      final questions = questionsSnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data()
      }).toList();
      
      // Find current question index
      final currentIndex = questions.indexWhere((q) => q['id'] == currentQuestionId);
      
      // If we're at the end or something went wrong
      if (currentIndex == -1 || currentIndex >= questions.length - 1) {
        // End the quiz
        await _firestore.collection('sessions').doc(sessionId).update({
          'etatQuestion': 'finished',
          'questionActiveId': null
        });
        return null;
      }
      
      // Move to next question
      final nextQuestion = questions[currentIndex + 1];
      await _firestore.collection('sessions').doc(sessionId).update({
        'questionActiveId': nextQuestion['id']
      });
      
      return nextQuestion['id'] as String;
    } catch (error) {
      print('Error moving to next question: $error');
      throw error;
    }
  }

  /// Register a participant in the session
  /// Returns ID of the participant
  Future<String> registerParticipant(String sessionId, String name) async {
    try {
      final participantRef = await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .add({
        'nom': name,
        'score': 0,
        'classement': 0,
        'icone': '',
        'idReponse': null
      });
      
      return participantRef.id;
    } catch (error) {
      print('Error registering participant: $error');
      throw error;
    }
  }

  /// Submit an answer for a participant
  /// Returns score for this answer
  Future<int> submitAnswer(String sessionId, String participantId, String responseId, int timeSpent) async {
    try {
      final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
      
      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }
      
      final sessionData = sessionDoc.data()!;
      final quizPath = sessionData['quizId'] as String;
      final quizId = quizPath.split('/')[2];
      final questionId = sessionData['questionActiveId'];
      
      if (questionId == null) {
        throw Exception('No active question in this session');
      }
      
      // Get the question to find the time limit
      final questionDoc = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(questionId)
          .get();
      
      if (!questionDoc.exists) {
        throw Exception('Question not found');
      }
      
      final questionData = questionDoc.data()!;
      final timeLimit = questionData['temps'] as int;
      
      // Check if the response is correct
      final responseDoc = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(questionId)
          .collection('reponses')
          .doc(responseId)
          .get();
      
      if (!responseDoc.exists) {
        throw Exception('Response not found');
      }
      
      final responseData = responseDoc.data()!;
      
      // Update votes count for this response
      await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(questionId)
          .collection('reponses')
          .doc(responseId)
          .update({
        'votes': FieldValue.increment(1)
      });
      
      // Calculate score - only if correct answer
      int score = 0;
      if (responseData['estCorrecte'] == true) {
        // Calculate score based on time spent
        // Faster answers get higher scores
        score = max(0, ((timeLimit - timeSpent) * (30 / timeLimit)).round());
      }
      
      // Update participant's response and score
      final participantDoc = await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .doc(participantId)
          .get();
      
      if (!participantDoc.exists) {
        throw Exception('Participant not found');
      }
      
      final participantData = participantDoc.data()!;
      final newTotalScore = (participantData['score'] as int) + score;
      
      await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .doc(participantId)
          .update({
        'idReponse': responseId,
        'score': newTotalScore
      });
      
      // Update leaderboard
      await updateLeaderboard(sessionId);
      
      return score;
    } catch (error) {
      print('Error submitting answer: $error');
      throw error;
    }
  }

  /// Update the leaderboard for a session
  Future<void> updateLeaderboard(String sessionId) async {
    try {
      // Get all participants and sort by score
      final participantsSnapshot = await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .get();
      
      final participants = participantsSnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data()
      }).toList();
      
      // Sort by score descending
      participants.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
      
      // Update rankings
      for (var i = 0; i < participants.length; i++) {
        final rank = i + 1;
        await _firestore
            .collection('sessions')
            .doc(sessionId)
            .collection('participants')
            .doc(participants[i]['id'] as String)
            .update({'classement': rank});
      }
    } catch (error) {
      print('Error updating leaderboard: $error');
      throw error;
    }
  }

  /// Get current leaderboard for a session
  /// Returns sorted array of participants
  Future<List<Map<String, dynamic>>> getLeaderboard(String sessionId) async {
    try {
      final participantsSnapshot = await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .get();
      
      final participants = participantsSnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data()
      }).toList();
      
      // Sort by ranking (classement)
      participants.sort((a, b) => 
          (a['classement'] as int).compareTo(b['classement'] as int));
      
      return participants;
    } catch (error) {
      print('Error getting leaderboard: $error');
      throw error;
    }
  }

  /// End a session and clean up resources if needed
  Future<void> endSession(String sessionId) async {
    try {
      await _firestore.collection('sessions').doc(sessionId).update({
        'etatQuestion': 'finished',
        'questionActiveId': null
      });
    } catch (error) {
      print('Error ending session: $error');
      throw error;
    }
  }
}