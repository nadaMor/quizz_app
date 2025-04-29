import 'package:flutter/material.dart';
import 'package:quizz_app/test/quizzService.dart';

class EditQuizScreen extends StatefulWidget {
  final String quizId;
  final String adminId;

  const EditQuizScreen({
    Key? key,
    required this.quizId,
    required this.adminId,
  }) : super(key: key);

  @override
  State<EditQuizScreen> createState() => _EditQuizScreenState();
}

class _EditQuizScreenState extends State<EditQuizScreen> {
  final QuizService _quizService = QuizService();
  final _titleFormKey = GlobalKey<FormState>();
  final _questionFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  
  bool _isLoading = true;
  bool _isSaving = false;
  Map<String, dynamic>? _quiz;
  List<Map<String, dynamic>> _questions = [];
  
  String? _editingQuestionId;
  int _editingQuestionIndex = -1;
  final _questionController = TextEditingController();
  final List<TextEditingController> _responseControllers = [];
  final List<bool> _correctAnswers = [];
  final List<String> _responseIds = [];
  int _timeLimit = 30;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _questionController.dispose();
    for (var controller in _responseControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadQuiz() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load quiz details
      final quiz = await _quizService.getQuizById(widget.quizId);
      
      // Load questions
      final questions = await _quizService.getQuestions(widget.quizId);
      
      setState(() {
        _quiz = quiz;
        _questions = questions;
        _titleController.text = quiz['titre'];
        _isLoading = false;
      });
    } catch (error) {
      print('Error loading quiz: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load quiz: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateQuizTitle() async {
    if (!_titleFormKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _quizService.updateQuizTitle(widget.quizId, _titleController.text.trim());
      
      setState(() {
        _quiz!['titre'] = _titleController.text.trim();
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quiz title updated successfully!')),
      );
    } catch (error) {
      print('Error updating quiz title: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update quiz title: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isSaving = false;
      });
    }
  }

  void _startAddQuestion() {
    _resetQuestionForm();
    _showQuestionDialog(isEditing: false);
  }

  void _startEditQuestion(int questionIndex) {
    final question = _questions[questionIndex];
    
    _resetQuestionForm();
    
    // Set question data
    _editingQuestionId = question['id'];
    _editingQuestionIndex = questionIndex;
    _questionController.text = question['question'];
    _timeLimit = question['temps'];
    
    // Set response data
    final responses = question['responses'] as List;
    for (var i = 0; i < responses.length; i++) {
      final response = responses[i];
      
      if (_responseControllers.length <= i) {
        _responseControllers.add(TextEditingController());
        _correctAnswers.add(false);
        _responseIds.add('');
      }
      
      _responseControllers[i].text = response['reponse'];
      _correctAnswers[i] = response['estCorrecte'];
      _responseIds[i] = response['id'];
    }
    
    _showQuestionDialog(isEditing: true);
  }

  void _resetQuestionForm() {
    _questionController.clear();
    _responseControllers.clear();
    _correctAnswers.clear();
    _responseIds.clear();
    _timeLimit = 30;
    _editingQuestionId = null;
    _editingQuestionIndex = -1;
    
    // Add 4 default response fields
    for (int i = 0; i < 4; i++) {
      _responseControllers.add(TextEditingController());
      _correctAnswers.add(false);
      _responseIds.add('');
    }
  }

  void _showQuestionDialog({required bool isEditing}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Edit Question' : 'Add New Question'),
        content: SingleChildScrollView(
          child: Form(
            key: _questionFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _questionController,
                  decoration: InputDecoration(
                    labelText: 'Question',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a question';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),
                
                // Time limit slider
                Row(
                  children: [
                    Icon(Icons.timer, size: 16),
                    SizedBox(width: 4),
                    Text('Time: $_timeLimit sec'),
                  ],
                ),
                Slider(
                  value: _timeLimit.toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11,
                  onChanged: (value) {
                    setState(() {
                      _timeLimit = value.round();
                    });
                  },
                ),
                
                Divider(),
                Text(
                  'Answer Options',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                
                // Response fields
                for (int i = 0; i < _responseControllers.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _correctAnswers[i],
                          onChanged: (value) {
                            setState(() {
                              _correctAnswers[i] = value ?? false;
                            });
                          },
                        ),
                        Expanded(
                          child: TextFormField(
                            controller: _responseControllers[i],
                            decoration: InputDecoration(
                              labelText: 'Answer ${i + 1}',
                              border: OutlineInputBorder(),
                              hintText: i < 2 ? 'Required' : 'Optional',
                              isDense: true,
                            ),
                            validator: (value) {
                              if (i < 2 && (value == null || value.trim().isEmpty)) {
                                return 'At least 2 answers required';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_questionFormKey.currentState!.validate()) {
                // Ensure at least one answer is marked as correct
                if (!_correctAnswers.contains(true)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Please mark at least one answer as correct'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                
                Navigator.of(context).pop();
                isEditing ? _updateQuestion() : _addQuestion();
              }
            },
            child: Text(isEditing ? 'SAVE' : 'ADD'),
          ),
        ],
      ),
    );
  }

  Future<void> _addQuestion() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final questionText = _questionController.text.trim();
      final questionId = await _quizService.addQuestion(widget.quizId, questionText, _timeLimit);
      
      // Add responses
      final responses = <Map<String, dynamic>>[];
      for (int i = 0; i < _responseControllers.length; i++) {
        final responseText = _responseControllers[i].text.trim();
        if (responseText.isNotEmpty) {
          final responseId = await _quizService.addResponse(
            widget.quizId, 
            questionId, 
            responseText, 
            _correctAnswers[i]
          );
          
          responses.add({
            'id': responseId,
            'reponse': responseText,
            'estCorrecte': _correctAnswers[i],
            'votes': 0
          });
        }
      }

      // Add to local list
      final newQuestion = {
        'id': questionId,
        'question': questionText,
        'temps': _timeLimit,
        'responses': responses,
      };

      setState(() {
        _questions.add(newQuestion);
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Question added successfully!')),
      );
    } catch (error) {
      print('Error adding question: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add question: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<void> _updateQuestion() async {
    if (_editingQuestionId == null || _editingQuestionIndex < 0) return;
    
    setState(() {
      _isSaving = true;
    });

    try {
      final questionText = _questionController.text.trim();
      
      // Update question
      await _quizService.updateQuestion(
        widget.quizId, 
        _editingQuestionId!, 
        questionText, 
        _timeLimit
      );
      
      // Update responses
      final updatedResponses = <Map<String, dynamic>>[];
      
      // Process each response
      for (int i = 0; i < _responseControllers.length; i++) {
        final responseText = _responseControllers[i].text.trim();
        if (responseText.isEmpty) continue;
        
        String responseId = _responseIds[i];
        
        if (responseId.isEmpty) {
          // Create new response
          responseId = await _quizService.addResponse(
            widget.quizId, 
            _editingQuestionId!, 
            responseText, 
            _correctAnswers[i]
          );
        } else {
          // Update existing response
          await _quizService.updateResponse(
            widget.quizId, 
            _editingQuestionId!, 
            responseId, 
            responseText, 
            _correctAnswers[i]
          );
        }
        
        updatedResponses.add({
          'id': responseId,
          'reponse': responseText,
          'estCorrecte': _correctAnswers[i],
          'votes': 0
        });
      }
      
      // Update local data
      final updatedQuestion = {
        'id': _editingQuestionId,
        'question': questionText,
        'temps': _timeLimit,
        'responses': updatedResponses,
      };
      
      setState(() {
        _questions[_editingQuestionIndex] = updatedQuestion;
        _isSaving = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Question updated successfully!')),
      );
    } catch (error) {
      print('Error updating question: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update question: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<void> _deleteQuestion(int index) async {
    final question = _questions[index];
    final questionId = question['id'];
    
    // Confirm deletion
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Question?'),
        content: Text('This action cannot be undone. Are you sure you want to delete this question?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('DELETE', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirm != true) return;
    
    setState(() {
      _isSaving = true;
    });

    try {
      await _quizService.deleteQuestion(widget.quizId, questionId);
      
      setState(() {
        _questions.removeAt(index);
        _isSaving = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Question deleted successfully!')),
      );
    } catch (error) {
      print('Error deleting question: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete question: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<void> _deleteQuiz() async {
    // Confirm deletion
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Quiz?'),
        content: Text('This will permanently delete this quiz and all its questions. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('DELETE', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirm != true) return;
    
    setState(() {
      _isSaving = true;
    });

    try {
      await _quizService.deleteQuiz(widget.quizId);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quiz deleted successfully!')),
      );
      
      Navigator.of(context).pop(); // Return to dashboard
    } catch (error) {
      print('Error deleting quiz: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete quiz: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Quiz'),
        actions: [
          IconButton(
            icon: Icon(Icons.delete),
            onPressed: _isSaving ? null : _deleteQuiz,
            tooltip: 'Delete Quiz',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _buildQuizEditor(),
      floatingActionButton: FloatingActionButton(
        onPressed: _isSaving ? null : _startAddQuestion,
        child: Icon(Icons.add),
        tooltip: 'Add Question',
      ),
    );
  }

  Widget _buildQuizEditor() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quiz title editor
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _titleFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quiz Title',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _titleController,
                            decoration: InputDecoration(
                              border: OutlineInputBorder(),
                              hintText: 'Enter quiz title',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Title is required';
                              }
                              return null;
                            },
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _isSaving ? null : _updateQuizTitle,
                          child: Text('UPDATE'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          SizedBox(height: 24),
          
          // Questions section
          Text(
            'Questions (${_questions.length})',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          
          if (_questions.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(Icons.question_mark, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'No questions yet',
                      style: TextStyle(fontSize: 16),
                    ),
                    SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _startAddQuestion,
                      icon: Icon(Icons.add),
                      label: Text('ADD QUESTION'),
                    ),
                  ],
                ),
              ),
            ),
          
          if (_questions.isNotEmpty)
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _questions.length,
              itemBuilder: (context, index) {
                final question = _questions[index];
                final responses = question['responses'] as List;
                final correctResponse = responses.firstWhere(
                  (r) => r['estCorrecte'] == true, 
                  orElse: () => {'reponse': 'None'}
                );
                
                return Card(
                  margin: EdgeInsets.only(bottom: 8),
                  child: ExpansionTile(
                    title: Text(
                      question['question'],
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${responses.length} answers • ${question['temps']} seconds',
                      style: TextStyle(fontSize: 12),
                    ),
                    leading: CircleAvatar(child: Text('${index + 1}')),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit),
                          onPressed: () => _startEditQuestion(index),
                          tooltip: 'Edit Question',
                        ),
                        IconButton(
                          icon: Icon(Icons.delete),
                          onPressed: () => _deleteQuestion(index),
                          tooltip: 'Delete Question',
                        ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Correct answer: ${correctResponse['reponse']}',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text('All answers:'),
                            for (var response in responses)
                              Padding(
                                padding: const EdgeInsets.only(left: 16.0, top: 4),
                                child: Text(
                                  '• ${response['reponse']}',
                                  style: TextStyle(
                                    color: response['estCorrecte'] == true
                                      ? Colors.green
                                      : null,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            
          if (_isSaving)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}