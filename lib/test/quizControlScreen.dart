import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quizz_app/test/sessionService.dart'; // Updated import path
// Import the file where LeaderboardScreen is defined
import 'package:quizz_app/test/quizz_screen.dart'; // Assuming the file path based on your project structure

class QuizControlScreen extends StatefulWidget {
  final String sessionId;
  final String quizId;

  const QuizControlScreen({
    Key? key,
    required this.sessionId,
    required this.quizId,
  }) : super(key: key);

  @override
  State<QuizControlScreen> createState() => _QuizControlScreenState();
}

class _QuizControlScreenState extends State<QuizControlScreen> {
  final SessionService _sessionService = SessionService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String? _currentQuestionId;
  String? _currentQuestionText;
  int _currentQuestionIndex = 0;
  int _totalQuestions = 0;
  bool _isLoading = true;
  bool _isQuestionActive = false;
  bool _isQuizFinished = false;
  int _participantCount = 0;
  int _answeredCount = 0;
  bool _processingNextQuestion = false;
  Timer? _questionTimer;
  int _timeRemaining = 0;
  StreamSubscription? _sessionSubscription;
  StreamSubscription? _participantsSubscription;
  StreamSubscription? _answersSubscription;
  List<Map<String, dynamic>> _topParticipants = [];

  @override
  void initState() {
    super.initState();
    _loadQuizData();
    _setupSessionListener();
    _setupParticipantsListener();
  }

  @override
  void dispose() {
    _sessionSubscription?.cancel();
    _participantsSubscription?.cancel();
    _answersSubscription?.cancel();
    _questionTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadQuizData() async {
    try {
      // Get total number of questions
      final questionsSnapshot = await _firestore
          .collection('quizzes')
          .doc(widget.quizId)
          .collection('questions')
          .get();
      
      setState(() {
        _totalQuestions = questionsSnapshot.size;
      });

      // Get current session state
      final sessionDoc = await _firestore
          .collection('sessions')
          .doc(widget.sessionId)
          .get();
      
      if (sessionDoc.exists) {
        final data = sessionDoc.data()!;
        setState(() {
          _currentQuestionId = data['questionActiveId'];
          _currentQuestionIndex = data['questionActiveIndex'] ?? 0;
          _isQuestionActive = data['etatQuestion'] == 'active';
          _isQuizFinished = data['etatQuestion'] == 'finished';
          _isLoading = false;
        });
        
        if (_currentQuestionId != null) {
          _loadQuestionText(_currentQuestionId!);
          _setupQuestionTimer(_currentQuestionId!);
        }
      }
    } catch (error) {
      print('Error loading quiz data: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load quiz data: ${error.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _setupSessionListener() {
    _sessionSubscription = _firestore
        .collection('sessions')
        .doc(widget.sessionId)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists) return;
      
      final data = snapshot.data()!;
      final questionId = data['questionActiveId'];
      final status = data['etatQuestion'];
      
      setState(() {
        _isQuestionActive = status == 'active';
        _isQuizFinished = status == 'finished';
        _currentQuestionIndex = data['questionActiveIndex'] ?? 0;
      });
      
      if (questionId != null && questionId != _currentQuestionId) {
        setState(() {
          _currentQuestionId = questionId;
          _processingNextQuestion = false;
        });
        
        _loadQuestionText(questionId);
        _setupQuestionTimer(questionId);
        _resetAnsweredCount();
      }
      
      if (status == 'finished' && mounted) {
        _navigateToLeaderboard();
      }
    });
  }

  void _setupParticipantsListener() {
    _participantsSubscription = _sessionService
        .getParticipantsStream(widget.sessionId)
        .listen((participants) {
      setState(() {
        _participantCount = participants.size;
      });
      
      // Get top 3 participants
    List<Map<String, dynamic>> topList = [];
    for (var doc in participants.docs) {
      final data = doc.data() as Map<String, dynamic>? ?? {}; // Explicit cast and null check
      topList.add({
        'id': doc.id,
        ...data, // Now we're sure this is a Map
      });
    }
      
      // Sort by score
      topList.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
      
      // Take top 3 or less
      setState(() {
        _topParticipants = topList.take(3).toList();
      });
    });
  }

  void _setupAnswersListener(String questionId) {
    _answersSubscription?.cancel();
    
    _answersSubscription = _firestore
        .collection('sessions')
        .doc(widget.sessionId)
        .collection('participants')
        .snapshots()
        .listen((snapshot) {
      // Count how many participants have answered the current question
      int answered = 0;
      
      Future.forEach(snapshot.docs, (doc) async {
        final answersSnapshot = await _firestore
            .collection('sessions')
            .doc(widget.sessionId)
            .collection('participants')
            .doc(doc.id)
            .collection('answers')
            .where('questionId', isEqualTo: questionId)
            .get();
            
        if (answersSnapshot.docs.isNotEmpty) {
          answered++;
        }
      }).then((_) {
        setState(() {
          _answeredCount = answered;
        });
      });
    });
  }

  void _resetAnsweredCount() {
    setState(() {
      _answeredCount = 0;
    });
    
    if (_currentQuestionId != null) {
      _setupAnswersListener(_currentQuestionId!);
    }
  }

  Future<void> _loadQuestionText(String questionId) async {
    try {
      final questionDoc = await _firestore
          .collection('quizzes')
          .doc(widget.quizId)
          .collection('questions')
          .doc(questionId)
          .get();
      
      if (questionDoc.exists) {
        setState(() {
          _currentQuestionText = questionDoc.data()?['question'];
        });
      }
    } catch (error) {
      print('Error loading question text: $error');
    }
  }

  Future<void> _setupQuestionTimer(String questionId) async {
    _questionTimer?.cancel();
    
    try {
      final questionDoc = await _firestore
          .collection('quizzes')
          .doc(widget.quizId)
          .collection('questions')
          .doc(questionId)
          .get();
      
      if (questionDoc.exists) {
        final timeLimit = questionDoc.data()?['temps'] as int? ?? 30;
        
        // Check when the question started to calculate remaining time
        final sessionDoc = await _firestore
            .collection('sessions')
            .doc(widget.sessionId)
            .get();
            
        if (sessionDoc.exists) {
          final questionStartTime = sessionDoc.data()?['questionStartTime'] as Timestamp?;
          
          if (questionStartTime != null) {
            final elapsedSeconds = Timestamp.now().seconds - questionStartTime.seconds;
            final remaining = timeLimit - elapsedSeconds;
            
            setState(() {
              _timeRemaining = remaining > 0 ? remaining : 0;
            });
            
            if (remaining > 0) {
              _startTimer(remaining);
            }
          } else {
            setState(() {
              _timeRemaining = timeLimit;
            });
            _startTimer(timeLimit);
          }
        }
      }
    } catch (error) {
      print('Error setting up timer: $error');
    }
  }

  void _startTimer(int seconds) {
    _questionTimer?.cancel();
    
    setState(() {
      _timeRemaining = seconds;
    });
    
    _questionTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_timeRemaining > 0) {
          _timeRemaining--;
        } else {
          timer.cancel();
          // Auto-move to next question if time is up
          if (_isQuestionActive && !_processingNextQuestion) {
            _moveToNextQuestion();
          }
        }
      });
    });
  }

  Future<void> _moveToNextQuestion() async {
    if (_processingNextQuestion) return;
    
    setState(() {
      _processingNextQuestion = true;
    });
    
    try {
      final nextQuestionId = await _sessionService.moveToNextQuestion(widget.sessionId);
      
      if (nextQuestionId == null) {
        // End of quiz
        setState(() {
          _isQuizFinished = true;
          _processingNextQuestion = false;
        });
        
        _navigateToLeaderboard();
      } else {
        // Next question
        setState(() {
          _currentQuestionId = nextQuestionId;
          _currentQuestionIndex++;
          _processingNextQuestion = false;
        });
      }
    } catch (error) {
      print('Error moving to next question: $error');
      setState(() {
        _processingNextQuestion = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to move to next question: ${error.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToLeaderboard() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => LeaderboardScreen(
          sessionId: widget.sessionId,
          //isHost: true, // Pass this parameter if your LeaderboardScreen requires it
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz Control'),
        actions: [
          TextButton(
            onPressed: _isQuizFinished ? null : _navigateToLeaderboard,
            child: Text(
              'Leaderboard',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _buildQuizControlContent(),
    );
  }

  Widget _buildQuizControlContent() {
    return Column(
      children: [
        // Quiz progress info
        Container(
          padding: EdgeInsets.all(16),
          color: Theme.of(context).primaryColor.withOpacity(0.1),
          child: Column(
            children: [
              // Question progress
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_currentQuestionIndex + 1} of $_totalQuestions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Time: $_timeRemaining sec',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _timeRemaining <= 5 ? Colors.red : null,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              LinearProgressIndicator(
                value: (_currentQuestionIndex + 1) / _totalQuestions,
                backgroundColor: Colors.grey[300],
              ),
            ],
          ),
        ),
        
        // Current question
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Current question text
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Question',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          _currentQuestionText ?? 'No active question',
                          style: TextStyle(fontSize: 22),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),
                
                // Participant info
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Participants',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total: $_participantCount',
                              style: TextStyle(fontSize: 16),
                            ),
                            Text(
                              'Answered: $_answeredCount / $_participantCount',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),
                
                // Top participants
                if (_topParticipants.isNotEmpty)
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Top Participants',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[600],
                            ),
                          ),
                          SizedBox(height: 8),
                          ...List.generate(_topParticipants.length, (index) {
                            final participant = _topParticipants[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: _getColorForRank(index + 1),
                                    child: Text('${index + 1}'),
                                    radius: 16,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      participant['nom'] as String,
                                      style: TextStyle(fontSize: 16),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '${participant['score']} pts',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        
        // Control buttons
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: (_isQuestionActive && !_processingNextQuestion)
                      ? _moveToNextQuestion
                      : null,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    _currentQuestionIndex < _totalQuestions - 1
                        ? 'NEXT QUESTION'
                        : 'FINISH QUIZ',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getColorForRank(int rank) {
    if (rank == 1) return Colors.amber;
    if (rank == 2) return Colors.grey[400]!;
    if (rank == 3) return Colors.brown[300]!;
    return Colors.blue[100]!;
  }
}