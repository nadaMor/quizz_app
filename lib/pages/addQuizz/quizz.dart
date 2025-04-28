import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:quizz_app/services/auth_service.dart';
import 'package:quizz_app/services/quizz_services.dart';
import 'package:quizz_app/services/session_service.dart';
import 'appBar.dart';
import 'leftPanel.dart';
import 'rightPanel.dart';
import 'mainArea.dart';

class QuizzPage extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Map<String, dynamic>? existingQuizData;
  
  const QuizzPage({super.key, required this.userData, this.existingQuizData}); 
  
  @override
  State<QuizzPage> createState() => _QuizzState();
}

class _QuizzState extends State<QuizzPage> {
  int _selectedQuestionIndex = 0;
  List<Map<String, dynamic>> _questions = [];
  String? _quizId;
  String? _sessionId;
  String _quizTitle = 'New Quiz';
  Timer? _debounceTimer;
  int _selectedVisualization = 0;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;

  final QuizService _quizService = QuizService(); 
  final SessionService _sessionService = SessionService();

  final TextEditingController _titleController = TextEditingController();
  bool _isEditingTitle = true; // toujours en mode éditable pour l'instant


  @override
  void initState() {
    super.initState();
    if (widget.existingQuizData != null) {
      _loadExistingQuiz(widget.existingQuizData!);
      _quizTitle = widget.existingQuizData!['titre'] ?? 'New Quiz';
    } else {
      _createNewQuiz();
    }
     _titleController.text = _quizTitle;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _titleController.dispose();
  _searchController.dispose();
  super.dispose();
  }

  Future<void> _loadExistingQuiz(Map<String, dynamic> quizData) async {
    setState(() {
      _quizId = quizData['id'];
      _quizTitle = quizData['titre'] ?? 'New Quiz';
    });

    try {
      final questionsSnapshot = await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(quizData['id'])
          .collection('questions')
          .get();

      List<Map<String, dynamic>> loadedQuestions = [];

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

        loadedQuestions.add({
          'type': 'question',
          'id': questionDoc.id,
          'text': questionData['question'] ?? 'No question',
          'temps': questionData['temps'] ?? 30,
          'options': options,
          'correctOption': correctOptions,
          'votes': List<int>.generate(options.length, (index) => 0),
        });
      }

      setState(() {
        _questions = loadedQuestions;
      });
    } catch (e) {
      print('Error loading quiz: $e');
    }
  }

  Future<void> _createNewQuiz() async {
    final user = widget.userData;
    String? quizId = await _quizService.createNewQuiz(user['uid']);
    if (quizId != null) {
      setState(() {
        _quizId = quizId;
      });
      print('New quiz created with ID: $quizId');
    }
  }

  Future<void> _createNewSession() async {
    if (_quizId != null) {
      String? sessionId = await _sessionService.createNewSession(_quizId!);
      if (sessionId != null) {
        setState(() {
          _sessionId = sessionId;
        });
        print('Session created with ID: $sessionId');
      }
    }
  }

  Future<void> _addQuestion() async {
    if (_quizId == null) return;

    try {
      DocumentReference questionRef = await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(_quizId)
          .collection('questions')
          .add({
            'question': 'New Question',
            'temps': 30,
          });

      await questionRef.collection('reponses').add({
        'reponse': 'Option 1',
        'estCorrecte': false,
      });

      setState(() {
        _questions.add({
          'type': 'question',
          'id': questionRef.id,
          'text': 'New Question',
          'temps': 30,
          'options': ['Option 1'],
          'correctOption': [false],
          'votes': [0],
        });
      });

      if (_questions.length == 1) {
        _createNewSession();
      }
    } catch (e) {
      print('Error adding question: $e');
    }
  }

  Future<void> _updateQuizTitle(String newTitle) async {
    if (_quizId == null) return;
    
    setState(() {
      _quizTitle = newTitle;
    });
    
    try {
      await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(_quizId)
          .update({'titre': newTitle});
    } catch (e) {
      print('Error updating quiz title: $e');
    }
  }

  Future<void> _updateQuestionInFirestore(int questionIndex) async {
    if (_quizId == null || questionIndex >= _questions.length) return;

    final question = _questions[questionIndex];
    final questionId = question['id'];

    try {
      await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(_quizId)
          .collection('questions')
          .doc(questionId)
          .update({
            'question': question['text'] ?? question['question'],
            'temps': question['temps'] ?? 30,
          });

      final responsesRef = FirebaseFirestore.instance
          .collection('quizzes')
          .doc(_quizId)
          .collection('questions')
          .doc(questionId)
          .collection('reponses');

      final existingResponses = await responsesRef.get();
      
      // Delete all existing responses
      for (var doc in existingResponses.docs) {
        await doc.reference.delete();
      }

      // Add all current options as new responses
      for (int i = 0; i < question['options'].length; i++) {
        await responsesRef.add({
          'reponse': question['options'][i],
          'estCorrecte': question['correctOption'][i],
        });
      }
    } catch (e) {
      print('Error updating question: $e');
    }
  }

  void _debounce(VoidCallback callback) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), callback);
  }

  void _selectQuestion(int index) {
    setState(() {
      _selectedQuestionIndex = index;
    });
  }

  void _removeQuestion(int index) async {
    if (_quizId == null || index >= _questions.length) return;

    try {
      await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(_quizId)
          .collection('questions')
          .doc(_questions[index]['id'])
          .delete();

      setState(() {
        _questions.removeAt(index);
        if (_selectedQuestionIndex >= index && _selectedQuestionIndex > 0) {
          _selectedQuestionIndex--;
        }
      });
    } catch (e) {
      print('Error deleting question: $e');
    }
  }

  void _addLeaderboard(String title) {
    setState(() {
      _questions.add({
        'type': 'leaderboard',
        'title': title,
        'entries': [
          {'name': 'user1', 'score': 0},
          {'name': 'user2', 'score': 0},
          {'name': 'user3', 'score': 0},
        ]
      });
    });
  }

  void _updateOptionCorrect(int optionIndex, bool? isCorrect) {
    final currentItem = _questions[_selectedQuestionIndex];
    setState(() {
      for (int i = 0; i < currentItem['correctOption'].length; i++) {
        currentItem['correctOption'][i] = false;
      }
      currentItem['correctOption'][optionIndex] = isCorrect ?? false;
      _updateQuestionInFirestore(_selectedQuestionIndex);
    });
  }

  void _updateOptionText(int optionIndex, String newText) {
    setState(() {
      _questions[_selectedQuestionIndex]['options'][optionIndex] = newText;
      _debounce(() => _updateQuestionInFirestore(_selectedQuestionIndex));
    });
  }

  void _removeOption(int optionIndex) {
    setState(() {
      final currentItem = _questions[_selectedQuestionIndex];
      currentItem['options'].removeAt(optionIndex);
      currentItem['correctOption'].removeAt(optionIndex);
      currentItem['votes'].removeAt(optionIndex);
      _updateQuestionInFirestore(_selectedQuestionIndex);
    });
  }

  void _addOption() {
    setState(() {
      final currentItem = _questions[_selectedQuestionIndex];
      currentItem['options'].add('New Option');
      currentItem['correctOption'].add(false);
      currentItem['votes'].add(0);
      _updateQuestionInFirestore(_selectedQuestionIndex);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: QuizzAppBar(
        title: _quizTitle,
        isEditing: _isEditingTitle,
        titleController: _titleController,
        isSearchVisible: _isSearchVisible,
        searchController: _searchController,
        onSearchToggle: () {
          setState(() {
            _isSearchVisible = !_isSearchVisible;
          });
        },
        onLogout: () async {
          await AuthService().signout(context: context);
        },
        onTitleChanged: (value) {
          _debounce(() {
            _updateQuizTitle(value);
          });
        },
      ),
      body: SafeArea(
        child: Column(
          children: [
            
            Expanded(
              child: Row(
                children: [
                  LeftSidebar(
                    questions: _questions,
                    selectedQuestionIndex: _selectedQuestionIndex,
                    onQuestionSelected: _selectQuestion,
                    onQuestionRemoved: _removeQuestion,
                    onAddQuestion: _addQuestion,
                    onLeaderboardAdded: _addLeaderboard,
                  ),
                  Expanded(
                    child: _questions.isEmpty 
                        ? Center(child: Text('No questions. Add a question to start.'))
                        : Row(
                            children: [
                              // In your QuizzPage build method:
                              MainContent(
                                currentItem: _questions[_selectedQuestionIndex],
                                selectedVisualization: _selectedVisualization,
                                selectedQuestionIndex: _selectedQuestionIndex,
                                onQuestionTextChanged: (value) {
                                  setState(() {
                                    _questions[_selectedQuestionIndex]['text'] = value;
                                    _questions[_selectedQuestionIndex]['question'] = value;
                                  });
                                  _debounce(() => _updateQuestionInFirestore(_selectedQuestionIndex));
                                },
                                onTimeChanged: (time) {
                                  setState(() {
                                    _questions[_selectedQuestionIndex]['temps'] = time;
                                  });
                                  _debounce(() => _updateQuestionInFirestore(_selectedQuestionIndex));
                                },
                              ),
                              RightPanel(
                                currentItem: _questions[_selectedQuestionIndex],
                                selectedVisualization: _selectedVisualization,
                                onVisualizationChanged: (type) {
                                  setState(() {
                                    _selectedVisualization = type;
                                  });
                                },
                                onOptionCorrectChanged: _updateOptionCorrect,
                                onOptionTextChanged: _updateOptionText,
                                onOptionRemoved: _removeOption,
                                onAddOption: _addOption,
                                quizId: _quizId!,
                                questionId: _questions[_selectedQuestionIndex]['id'],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}