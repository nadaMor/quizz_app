import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class SessionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate a random session code
  static String generateSessionCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Removed confusing characters
    const codeLength = 6;
    
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        codeLength, 
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  /// Create a new session for a quiz
  /// Returns the session data including ID and code
  Future<Map<String, dynamic>> createSession(String quizId) async {
    try {
      // Generate unique session code
      String sessionCode;
      QuerySnapshot existingCodes;
      
      do {
        sessionCode = generateSessionCode();
        existingCodes = await _firestore
            .collection('sessions')
            .where('code', isEqualTo: sessionCode)
            .get();
      } while (existingCodes.docs.isNotEmpty);

      // Create the session
      final sessionRef = await _firestore.collection('sessions').add({
        'code': sessionCode,
        'quizId': '/quizzes/$quizId',
        'etatQuestion': 'waiting', // waiting, active, finished
        'questionActiveId': null,
        'questionActiveIndex': -1,
        'dateCreation': FieldValue.serverTimestamp(),
      });

      return {
        'id': sessionRef.id,
        'code': sessionCode,
      };
    } catch (error) {
      print('Error creating session: $error');
      throw error;
    }
  }

  /// Find session by code
  /// Returns the session document if found
  Future<DocumentSnapshot> findSessionByCode(String code) async {
    try {
      final sessionsQuery = await _firestore
          .collection('sessions')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();

      if (sessionsQuery.docs.isEmpty) {
        throw Exception('Session not found');
      }

      return sessionsQuery.docs.first;
    } catch (error) {
      print('Error finding session: $error');
      throw error;
    }
  }

  /// Join a session as a participant
  /// Returns participant data including session ID and participant ID
  Future<Map<String, dynamic>> joinSession(String sessionCode, String participantName) async {
    try {
      // Find session by code
      final session = await findSessionByCode(sessionCode);
      final sessionId = session.id;
      final sessionData = session.data() as Map<String, dynamic>;
      
      // Check if session is joinable (not finished)
      if (sessionData['etatQuestion'] == 'finished') {
        throw Exception('This quiz session has ended');
      }

      // Create participant document
      final participantRef = await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .add({
        'nom': participantName,
        'score': 0,
        'classement': 0,
        'dateJoin': FieldValue.serverTimestamp(),
      });

      return {
        'sessionId': sessionId,
        'participantId': participantRef.id,
      };
    } catch (error) {
      print('Error joining session: $error');
      throw error;
    }
  }

  /// Start the quiz session
  Future<void> startQuizSession(String sessionId) async {
    try {
      // Get the quiz ID
      final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }
      
      final sessionData = sessionDoc.data()!;
      final quizPath = sessionData['quizId'] as String;
      final quizId = quizPath.split('/').last;
      
      // Get the first question
      final questionsSnapshot = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .limit(1)
          .get();
      
      if (questionsSnapshot.docs.isEmpty) {
        throw Exception('No questions found for this quiz');
      }
      
      final firstQuestionId = questionsSnapshot.docs.first.id;
      
      // Update session state
      await _firestore.collection('sessions').doc(sessionId).update({
        'etatQuestion': 'active',
        'questionActiveId': firstQuestionId,
        'questionActiveIndex': 0,
        'questionStartTime': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      print('Error starting quiz session: $error');
      throw error;
    }
  }

  /// Move to the next question
  /// Returns the next question ID or null if end of quiz
  Future<String?> moveToNextQuestion(String sessionId) async {
    try {
      // Get current session data
      final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }
      
      final sessionData = sessionDoc.data()!;
      final quizPath = sessionData['quizId'] as String;
      final quizId = quizPath.split('/').last;
      final currentIndex = sessionData['questionActiveIndex'] as int;
      
      // Get all questions to find the next one
      final questionsSnapshot = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .get();
      
      final questions = questionsSnapshot.docs;
      
      // Check if we're at the end
      if (currentIndex >= questions.length - 1) {
        // No more questions, end the quiz
        await _firestore.collection('sessions').doc(sessionId).update({
          'etatQuestion': 'finished',
          'questionActiveId': null,
        });
        return null;
      }
      
      // Get next question
      final nextIndex = currentIndex + 1;
      final nextQuestionId = questions[nextIndex].id;

      // First set to waiting to ensure the change is detected
      await _firestore.collection('sessions').doc(sessionId).update({
        'etatQuestion': 'waiting',
        'questionActiveId': null,
      });
      
      // Small delay to ensure the waiting state is processed first
      await Future.delayed(Duration(milliseconds: 500));
      
      // Then update to active with the new question
      await _firestore.collection('sessions').doc(sessionId).update({
        'etatQuestion': 'active',
        'questionActiveId': nextQuestionId,
        'questionActiveIndex': nextIndex,
        'questionStartTime': FieldValue.serverTimestamp(),
      });
      
      return nextQuestionId;
    } catch (error) {
      print('Error moving to next question: $error');
      throw error;
    }
  }
  /// Submit an answer for a question
  /// Returns the score earned for this answer
  Future<int> submitAnswer(
    String sessionId,
    String participantId,
    String responseId,
    int timeSpent
  ) async {
    try {
      // Get session data
      final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
      if (!sessionDoc.exists) {
        throw Exception('Session not found');
      }
      
      final sessionData = sessionDoc.data()!;
      final quizPath = sessionData['quizId'] as String;
      final quizId = quizPath.split('/').last;
      
      // Get active question ID
      final activeQuestionId = sessionData['questionActiveId'];
      if (activeQuestionId == null) {
        throw Exception('No active question in this session');
      }
      
      // Check if the question is still active
      if (sessionData['etatQuestion'] != 'active') {
        throw Exception('Question is no longer active');
      }
      
      // Get question data to check time limit
      final questionDoc = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(activeQuestionId)
          .get();
      
      if (!questionDoc.exists) {
        throw Exception('Question not found');
      }
      
      final questionData = questionDoc.data()!;
      final timeLimit = questionData['temps'] as int;
      
      // Validate if the answer is within time limit
      if (timeSpent > timeLimit) { // seconds
        return 0; // No points if time exceeded
      }
      
      // Get the response to check if it's correct
      final responseDoc = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(activeQuestionId)
          .collection('reponses')
          .doc(responseId)
          .get();
      
      if (!responseDoc.exists) {
        throw Exception('Response not found');
      }
      
      final responseData = responseDoc.data()!;
      final isCorrect = responseData['estCorrecte'] as bool;
      
      // Calculate score based on correctness and time spent
      int score = 0;
      if (isCorrect) {
        // Score calculation formula - can be adjusted as needed
        // Example: Max 1000 points, losing points as time passes
        // Faster answers get more points
        score = (1000 * (1 - timeSpent / timeLimit)).round();
        score = score < 100 ? 100 : score; // Minimum 100 points for correct answers
      }
      
      // Record the answer in the session's participant document
      await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .doc(participantId)
          .collection('answers')
          .add({
            'questionId': activeQuestionId,
            'responseId': responseId,
            'timeSpent': timeSpent,
            'isCorrect': isCorrect,
            'score': score,
            'timestamp': FieldValue.serverTimestamp(),
          });
      
      // Update the participant's total score
      await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .doc(participantId)
          .update({
            'score': FieldValue.increment(score),
          });
      
      // Return the score for this answer
      return score;
    } catch (error) {
      print('Error submitting answer: $error');
      throw error;
    }
  }

/// Get the leaderboard for a session
  Future<List<Map<String, dynamic>>> getLeaderboard(String sessionId) async {
    try {
      final participantsSnapshot = await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .orderBy('score', descending: true)
          .get();
      
      final participants = participantsSnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
      
      // Update rankings
      for (int i = 0; i < participants.length; i++) {
        participants[i]['classement'] = i + 1;
        
        // Update the ranking in Firestore
        await _firestore
            .collection('sessions')
            .doc(sessionId)
            .collection('participants')
            .doc(participants[i]['id'] as String)
            .update({
              'classement': i + 1,
            });
      }
      
      return participants;
    } catch (error) {
      print('Error getting leaderboard: $error');
      throw error;
    }
  }

// Add this method to the SessionService class
Stream<QuerySnapshot> getParticipantsStream(String sessionId) {
  return _firestore
      .collection('sessions')
      .doc(sessionId)
      .collection('participants')
      .snapshots();
}

// Add this method to your existing SessionService class

/// Save current leaderboard to quiz history
Future<void> saveLeaderboardToHistory(String sessionId) async {
  try {
    // Get session data to get quiz ID
    final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
    if (!sessionDoc.exists) {
      throw Exception('Session not found');
    }
    
    final sessionData = sessionDoc.data()!;
    final quizPath = sessionData['quizId'] as String;
    final quizId = quizPath.split('/').last;
    
    // Get the leaderboard
    final leaderboard = await getLeaderboard(sessionId);
    
    // Save to quiz history
    await _firestore
        .collection('quizzes')
        .doc(quizId)
        .collection('sessionHistory')
        .doc(sessionId)
        .set({
      'leaderboard': leaderboard,
      'timestamp': FieldValue.serverTimestamp(),
      'sessionCode': sessionData['code'],
    });
  } catch (error) {
    print('Error saving leaderboard to history: $error');
    throw error;
  }
}
}