import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quizz_app/services/session_service.dart';

class QuizScreen extends StatefulWidget {
  final String sessionId;
  final String participantId;
  final String participantName;

  const QuizScreen({
    Key? key,
    required this.sessionId,
    required this.participantId,
    required this.participantName,
  }) : super(key: key);

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final SessionService _sessionService = SessionService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String? _questionId;
  Map<String, dynamic>? _currentQuestion;
  List<Map<String, dynamic>> _responses = [];
  bool _answered = false;
  int _timeRemaining = 0;
  Timer? _timer;
  int _timeSpent = 0;
  int _score = 0;
  String _status = 'waiting'; // waiting, active, answered, finished

  @override
  void initState() {
    super.initState();
    _listenToSession();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Listen to session changes
  void _listenToSession() {
    _firestore
        .collection('sessions')
        .doc(widget.sessionId)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists) return;
      
      final data = snapshot.data()!;
      final questionId = data['questionActiveId'] as String?;
      final status = data['etatQuestion'] as String;
      
      setState(() {
        _status = status;
      });
      
      // Handle waiting state - reset question data when a question ends
      if (status == 'waiting') {
        setState(() {
          // Don't set _questionId to null here so we can detect when it changes
          _currentQuestion = null;
          _responses = [];
          _answered = false;
          _timeRemaining = 0;
        });
        _timer?.cancel();
      }

      // Check if there's a new active question
      if (status == 'active' && questionId != null && questionId != _questionId) {
        setState(() {
          _questionId = questionId;
        });
        _loadQuestion(questionId);
      }
      
      if (status == 'finished') {
        _showResultsScreen();
      }
    });
  }

  // Load question data
  Future<void> _loadQuestion(String questionId) async {
    setState(() {
      _answered = false;
      _responses = [];
      _timeSpent = 0;
    });
    
    try {
      // Get the quiz ID from the session document
      final sessionDoc = await _firestore
          .collection('sessions')
          .doc(widget.sessionId)
          .get();
          
      if (!sessionDoc.exists) {
        print('Session document not found');
        return;
      }
      
      final quizPath = sessionDoc.data()!['quizId'] as String;
      final quizId = quizPath.split('/').last;
      
      print('Loading question $questionId from quiz $quizId');
      
      // Get question data
      final questionDoc = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(questionId)
          .get();
      
      if (!questionDoc.exists) {
        print('Question document not found');
        return;
      }
      
      final questionData = questionDoc.data()!;
      
      // Get responses for this question
      final responsesSnapshot = await _firestore
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .doc(questionId)
          .collection('reponses')
          .get();
      
      final responses = responsesSnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
      
      // Update state with question data
      if (mounted) {
        setState(() {
          _currentQuestion = {
            'id': questionId,
            ...questionData,
          };
          _responses = responses;
          _timeRemaining = questionData['temps'] as int;
        });
        
        _startTimer();
      }
    } catch (error) {
      print('Error loading question: $error');
      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load question: ${error.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  // Start timer for question
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_timeRemaining > 0) {
          _timeRemaining--;
          _timeSpent++;
        } else {
          timer.cancel();
          if (!_answered) {
            _timeOut();
          }
        }
      });
    });
  }

  // Handle timeout
  void _timeOut() {
    setState(() {
      _answered = true;
    });
    
    // Submit a random answer or no answer logic here
    if (_responses.isNotEmpty) {
      _submitAnswer(_responses[0]['id'] as String);
    }
  }

  // Submit an answer
  Future<void> _submitAnswer(String responseId) async {
    if (_answered) return;
    
    setState(() {
      _answered = true;
    });
    
    _timer?.cancel();
    
    try {
      final score = await _sessionService.submitAnswer(
        widget.sessionId,
        widget.participantId,
        responseId,
        _timeSpent
      );
      
      setState(() {
        _score += score;
      });
      
      // Show feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Response submitted! You got $score points.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      print('Error submitting answer: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit answer. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Show results screen
  void _showResultsScreen() {
    // Implementation for results screen navigation
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => LeaderboardScreen(sessionId: widget.sessionId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_status == 'waiting') {
      return _buildWaitingScreen();
    } else if (_currentQuestion == null) {
      return _buildLoadingScreen();
    } else {
      return _buildQuestionScreen();
    }
  }

  // Waiting screen
  Widget _buildWaitingScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text('Waiting for quiz to start'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Welcome, ${widget.participantName}!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 20),
            Text(
              'Waiting for the presenter to start the quiz...',
              style: TextStyle(fontSize: 18),
            ),
            SizedBox(height: 30),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }

  // Loading screen
  Widget _buildLoadingScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text('Loading Question'),
      ),
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  // Question screen
  Widget _buildQuestionScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Score: $_score',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Timer
            LinearProgressIndicator(
              value: _timeRemaining / (_currentQuestion!['temps'] as int),
              backgroundColor: Colors.grey[300],
              color: _timeRemaining > 10 ? Colors.green : Colors.red,
            ),
            SizedBox(height: 8),
            Text(
              'Time remaining: $_timeRemaining seconds',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 24),
            
            // Question
            Text(
              _currentQuestion!['question'] as String,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32),
            
            // Responses
            Expanded(
              child: ListView.builder(
                itemCount: _responses.length,
                itemBuilder: (context, index) {
                  final response = _responses[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: ElevatedButton(
                      onPressed: _answered
                          ? null
                          : () => _submitAnswer(response['id'] as String),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: _answered && response['estCorrecte'] == true
                            ? Colors.green
                            : null,
                      ),
                      child: Text(
                        response['reponse'] as String,
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Simple Leaderboard Screen
class LeaderboardScreen extends StatefulWidget {
  final String sessionId;

  const LeaderboardScreen({Key? key, required this.sessionId}) : super(key: key);

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final SessionService _sessionService = SessionService();
  List<Map<String, dynamic>> _leaderboard = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    try {
      final leaderboard = await _sessionService.getLeaderboard(widget.sessionId);
      setState(() {
        _leaderboard = leaderboard;
        _isLoading = false;
      });
    } catch (error) {
      print('Error loading leaderboard: $error');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Leaderboard'),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _leaderboard.isEmpty
              ? Center(child: Text('No participants yet'))
              : ListView.builder(
                  itemCount: _leaderboard.length,
                  itemBuilder: (context, index) {
                    final participant = _leaderboard[index];
                    final rank = participant['classement'] as int;
                    final name = participant['nom'] as String;
                    final score = participant['score'] as int;
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _getColorForRank(rank),
                        child: Text(rank.toString()),
                      ),
                      title: Text(name),
                      trailing: Text(
                        '$score pts',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
    );
  }

  Color _getColorForRank(int rank) {
    if (rank == 1) return Colors.amber;
    if (rank == 2) return Colors.grey[400]!;
    if (rank == 3) return Colors.brown[300]!;
    return Colors.blue[100]!;
  }
}