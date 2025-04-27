import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class SessionService {
  final FirebaseFirestore _firestore;

  SessionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // Check if session exists by code
  Future<Map<String, dynamic>?> verifySessionCode(String code) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('sessions')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      
      final DocumentSnapshot doc = snapshot.docs.first;
      return {
        'sessionId': doc.id,
        'quizId': doc.get('quizId'),
      };
    } catch (e) {
      throw Exception('Error verifying session: $e');
    }
  }

  // Create a new session
  Future<String?> createNewSession(String quizId) async {
    final random = Random();
    String code = List.generate(8, (index) => random.nextInt(10).toString()).join();

    try {
      DocumentReference sessionRef = await _firestore.collection('sessions').add({
        'code': code,
        'etatQuestion': '',
        'questionActiveId': '',
        'quizId': _firestore.collection('quizzes').doc(quizId),
      });

      return sessionRef.id;
    } catch (e) {
      print('Error creating session: $e');
      return null;
    }
  }

  // Register a new participant (no authentication required)
  Future<String> registerParticipant({
    required String sessionId,
    required String name,
    String iconUrl = '',
  }) async {
    try {
      // Generate a unique participant ID
      final participantId = _generateParticipantId();
      
      await _firestore
          .collection('sessions')
          .doc(sessionId)
          .collection('participants')
          .doc(participantId)
          .set({
        'nom': name,
        'score': 0,
        'classement': 0,
        'icone': iconUrl,
      });

      return participantId; // Return the generated ID for future reference
    } catch (e) {
      throw Exception('Registration failed: $e');
    }
  }

  // Helper method to generate unique participant ID
  String _generateParticipantId() {
    final random = Random();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomNum = random.nextInt(10000);
    return 'participant_${timestamp}_$randomNum';
  }
}