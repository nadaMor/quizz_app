import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:quizz_app/test/auth_service.dart';
import 'package:quizz_app/services/quizz_services.dart';
import 'package:quizz_app/services/session_service.dart';
import 'package:fl_chart/fl_chart.dart';

class QuizzPage extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Map<String, dynamic>? existingQuizData;
  final VoidCallback? onQuizDeleted;

  const QuizzPage({
    super.key, 
    required this.userData, 
    this.existingQuizData,
    this.onQuizDeleted, 
  });

  @override
  State<QuizzPage> createState() => _QuizzPageState();
}

class _QuizzPageState extends State<QuizzPage> {
  final QuizService _quizService = QuizService();
  final SessionService _sessionService = SessionService();

  int _selectedQuestionIndex = 0;
  List<Map<String, dynamic>> _questions = [];
  String? _quizId;
  String? _sessionId;
  String _quizTitle = 'New Quiz';
  bool _isEditingTitle = true;
  bool _isSearchVisible = false;
  int _selectedVisualization = 0;
  
  Timer? _debounceTimer;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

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
    // Implementation here
  }

  Future<void> _createNewQuiz() async {
    // Implementation here
  }

  Future<void> _createNewSession() async {
    // Implementation here
  }

  Future<void> _addQuestion() async {
    // Implementation here
  }

  Future<void> _updateQuizTitle(String newTitle) async {
    // Implementation here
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

  Future<void> _removeQuestion(int index) async {
    // Implementation here
  }

  Future<Map<String, dynamic>> addLeaderboard(String quizId) async {
    // Implementation here
    return {};
  }

  void _updateOptionCorrect(int optionIndex, bool? isCorrect) {
    // Implementation here
  }

  void _updateOptionText(int optionIndex, String newText) {
    // Implementation here
  }

  void _removeOption(int optionIndex) {
    // Implementation here
  }

  void _addOption() {
    // Implementation here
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
        quizId: _quizId ?? '',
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
        onQuizDeleted: () {
          if (widget.onQuizDeleted != null) {
            widget.onQuizDeleted!();
          }
          if (mounted) Navigator.of(context).pop();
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
                    onLeaderboardAdded: (title) async {
                      final leaderboard = await addLeaderboard(_quizId ?? '');
                      setState(() {
                        _questions.add(leaderboard);
                      });
                    },
                  ),
                  Expanded(
                    child: _questions.isEmpty
                        ? Center(child: Text('No questions. Add a question to start.'))
                        : Row(
                            children: [
                              MainContent(
                                currentItem: _questions[_selectedQuestionIndex],
                                selectedVisualization: _selectedVisualization,
                                selectedQuestionIndex: _selectedQuestionIndex,
                                onQuestionTextChanged: (value) {
                                  setState(() {
                                    _questions[_selectedQuestionIndex]['text'] = value;
                                    _questions[_selectedQuestionIndex]['question'] = value;
                                  });
                                  //_debounce(() => _quizService.updateQuestion(_quizId!, _questions[_selectedQuestionIndex]));
                                },
                                onTimeChanged: (time) {
                                  setState(() {
                                    _questions[_selectedQuestionIndex]['temps'] = time;
                                  });
                                 // _debounce(() => _quizService.updateQuestion(_quizId!, _questions[_selectedQuestionIndex]));
                                },
                                quizService: _quizService,
                                quizId: _quizId ?? '',
                                sessionId: _sessionId ?? '',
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
                                quizId: _quizId ?? '',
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

class QuizzAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isSearchVisible;
  final TextEditingController searchController;
  final VoidCallback onSearchToggle;
  final VoidCallback onLogout;
  final String title;
  final bool isEditing;
  final TextEditingController? titleController;
  final Function(String)? onTitleChanged;
  final String quizId;
  final VoidCallback? onQuizDeleted;

  const QuizzAppBar({
    Key? key,
    required this.title,
    required this.isEditing,
    this.titleController,
    required this.isSearchVisible,
    required this.searchController,
    required this.onSearchToggle,
    required this.onLogout,
    this.onTitleChanged,
    required this.quizId,
    this.onQuizDeleted,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: isEditing
            ? TextField(
                controller: titleController,
                onChanged: onTitleChanged,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                decoration: const InputDecoration(
                  hintText: 'Enter quiz title',
                  border: InputBorder.none,
                ),
              )
            : Text(
                title,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
              ),
        actions: [
          _buildPresentButton(),
          const SizedBox(width: 10),
          _buildDeleteButton(context),
          const SizedBox(width: 10),
          _buildNotificationButton(),
          const SizedBox(width: 10),
          _buildProfileMenuButton(),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  Widget _buildPresentButton() {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minimumSize: const Size(36, 36),
      ),
      onPressed: () {
        debugPrint('Present button pressed');
      },
      child: const Text('Present', style: TextStyle(color: Colors.white)),
    );
  }

  Widget _buildDeleteButton(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color.fromARGB(255, 255, 3, 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minimumSize: const Size(36, 36),
      ),
      onPressed: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm Deletion'),
            content: const Text('Are you sure you want to delete this quiz?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );

        if (confirm == true) {
          //await QuizService().deleteQuiz(quizId);
          if (onQuizDeleted != null) {
            onQuizDeleted!();
          }
        }
      },
      child: const Text('Delete', style: TextStyle(color: Colors.white)),
    );
  }

  Widget _buildNotificationButton() {
    return PopupMenuButton(
      icon: const Icon(Icons.notifications),
      offset: const Offset(-10, 45),
      color: Colors.white,
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'notification',
          child: Row(
            children: [
              Icon(Icons.account_circle),
              SizedBox(width: 10),
              Text(
                'Patrick ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('has joined '),
              Text(
                'Quiz 1',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileMenuButton() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.account_circle),
      offset: const Offset(-10, 45),
      color: Colors.white,
      onSelected: (value) {
        if (value == 'logout') {
          onLogout();
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 20, color: Colors.black),
              SizedBox(width: 10),
              Text('Log out'),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class LeftSidebar extends StatelessWidget {
  final List<Map<String, dynamic>> questions;
  final int selectedQuestionIndex;
  final Function(int) onQuestionSelected;
  final Function(int) onQuestionRemoved;
  final VoidCallback onAddQuestion;
  final Function(String) onLeaderboardAdded;

  const LeftSidebar({
    Key? key,
    required this.questions,
    required this.selectedQuestionIndex,
    required this.onQuestionSelected,
    required this.onQuestionRemoved,
    required this.onAddQuestion,
    required this.onLeaderboardAdded,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size(36, 36),
                  ),
                  onPressed: onAddQuestion,
                  child: const Text('Q +', style: TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size(36, 36),
                  ),
                  onPressed: () => onLeaderboardAdded('Leaderboard'),
                  child: const Text('LB +', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: questions.length,
              itemBuilder: (context, index) => _buildQuestionTile(index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionTile(int index) {
    final item = questions[index];
    final isLeaderboard = item['type'] == 'leaderboard';

    final title = isLeaderboard
        ? (item['title'] ?? 'Untitled Leaderboard')
        : (item['text'] ?? item['question'] ?? 'Untitled Question');
        
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(
          color: selectedQuestionIndex == index ? Colors.blue : Colors.grey.shade300,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: ListTile(
        leading: Text('${index + 1}.', style: const TextStyle(fontWeight: FontWeight.bold)),
        title: Text(
          title,
          style: const TextStyle(fontSize: 14),
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.close, size: 18, color: Colors.red),
          onPressed: () => onQuestionRemoved(index),
        ),
        onTap: () => onQuestionSelected(index),
      ),
    );
  }
}

class MainContent extends StatelessWidget {
  final Map<String, dynamic> currentItem;
  final int selectedVisualization;
  final int selectedQuestionIndex;
  final Function(String) onQuestionTextChanged;
  final Function(int) onTimeChanged;
  final QuizService quizService;
  final String quizId;
  final String sessionId;

  const MainContent({
    Key? key,
    required this.currentItem,
    required this.selectedVisualization,
    required this.selectedQuestionIndex,
    required this.onQuestionTextChanged,
    required this.onTimeChanged,
    required this.quizService,
    required this.quizId,
    required this.sessionId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Join at url with code: 124368', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            if (currentItem['type'] != 'leaderboard') 
              _buildTimeLimitInput(),
            const SizedBox(height: 16),
            _buildContentCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeLimitInput() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('Time limit (seconds):', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 10),
        SizedBox(
          width: 80,
          child: TextFormField(
            initialValue: (currentItem['temps'] ?? 30).toString(),
            keyboardType: TextInputType.number,
            onChanged: (value) {
              final time = int.tryParse(value) ?? 30;
              onTimeChanged(time);
            },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContentCard() {
    if (currentItem['type'] == 'leaderboard') {
      return LeaderboardCard(
        leaderboard: currentItem,
        quizId: quizId,
        quizService: quizService,
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: TextEditingController(text: currentItem['text'] ?? currentItem['question'] ?? ''),
            onChanged: onQuestionTextChanged,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Enter question text',
            ),
          ),
          const SizedBox(height: 16),
          _buildVisualization(),
          const SizedBox(height: 16),
          _buildVotesLegend(),
        ],
      ),
    );
  }

  Widget _buildVisualization() {
    if (currentItem['type'] != 'question') {
      return Container();
    }

    final votes = (currentItem['votes'] as List).cast<int>();
    final maxVotes = votes.isNotEmpty ? votes.reduce((a, b) => a > b ? a : b) : 0;
    final colors = [Colors.red, Colors.blue, Colors.green, Colors.yellow];

    switch (selectedVisualization) {
      case 0: // Bar chart
        return Container(
          height: 250,
          padding: const EdgeInsets.all(16),
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVotes.toDouble() * 1.2,
              barTouchData: BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      int index = value.toInt();
                      if (index >= 0 && index < currentItem['options'].length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            currentItem['options'][index],
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      return Text(value.toInt().toString());
                    },
                  ),
                ),
              ),
              gridData: FlGridData(show: true),
              borderData: FlBorderData(show: false),
              barGroups: votes.asMap().entries.map((entry) {
                final index = entry.key;
                final voteCount = entry.value;
                return BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: voteCount.toDouble(),
                      color: colors[index % colors.length],
                      width: 24,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        );

      case 1: // Pie chart
        return SizedBox(
          height: 250,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 60,
              sections: votes.asMap().entries.map((entry) {
                final index = entry.key;
                final voteCount = entry.value;
                final total = votes.reduce((a, b) => a + b);
                return PieChartSectionData(
                  color: colors[index % colors.length],
                  value: voteCount.toDouble(),
                  title: total > 0 ? '${((voteCount / total) * 100).toStringAsFixed(1)}%' : '0%',
                  radius: 24,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }).toList(),
            ),
          ),
        );

      case 2: // Donut chart
        return SizedBox(
          height: 250,
          child: PieChart(
            PieChartData(
              sectionsSpace: 0,
              centerSpaceRadius: 80,
              sections: votes.asMap().entries.map((entry) {
                final index = entry.key;
                final voteCount = entry.value;
                return PieChartSectionData(
                  color: colors[index % colors.length],
                  value: voteCount.toDouble(),
                  title: '${currentItem['options'][index]}\n$voteCount',
                  radius: 24,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                );
              }).toList(),
            ),
          ),
        );

      default:
        return Container();
    }
  }

  Widget _buildVotesLegend() {
    if (currentItem['type'] != 'question') {
      return Container();
    }

    return VotesLegend(question: currentItem);
  }
}

class LeaderboardCard extends StatelessWidget {
  final Map<String, dynamic> leaderboard;
  final String? quizId;
  final QuizService? quizService;

  const LeaderboardCard({
    Key? key,
    required this.leaderboard,
    this.quizId,
    this.quizService,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final List<dynamic> participants = leaderboard['participants'] ?? [];
    
    final highestScore = participants.isNotEmpty 
        ? participants.map<int>((p) => p['score'] as int).reduce((a, b) => a > b ? a : b)
        : 1;
    
    final List<Color> barColors = [
      Colors.indigo,
      Colors.yellow,
      Colors.pink.shade200,
      Colors.blue.shade300,
      Colors.green.shade300,
    ];
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 5,
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: TextEditingController(text: leaderboard['title'] ?? 'Leaderboard'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            decoration: const InputDecoration(
              border: InputBorder.none,
            ),
            onChanged: (newValue) {
              if (quizService != null && quizId != null && leaderboard['id'] != null) {
                // Update logic here
              }
            },
          ),
          const SizedBox(height: 20),
          
          ...participants.asMap().entries.map((entry) {
            final index = entry.key;
            final participant = entry.value;
            
            final double barWidth = highestScore > 0 
                ? (participant['score'] as int) / highestScore 
                : 0;
            
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 65,
                        child: Text(
                          participant['name'] ?? 'Anonymous',
                          style: const TextStyle(fontSize: 18),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              height: 25,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 800),
                                  curve: Curves.easeInOut,
                                  height: 25,
                                  width: MediaQuery.of(context).size.width * 0.45 * barWidth,
                                  decoration: BoxDecoration(
                                    color: index < barColors.length 
                                        ? barColors[index] 
                                        : Colors.blue,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 70,
                        child: Text(
                          '${participant['score']} pt',
                          style: const TextStyle(
                            fontSize: 18, 
                            fontWeight: FontWeight.bold
                          ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

class RightPanel extends StatefulWidget {
  final Map<String, dynamic> currentItem;
  final int selectedVisualization;
  final Function(int) onVisualizationChanged;
  final Function(int, bool?) onOptionCorrectChanged;
  final Function(int, String) onOptionTextChanged;
  final Function(int) onOptionRemoved;
  final VoidCallback onAddOption;
  final String quizId;
  final String questionId;

  const RightPanel({
    Key? key,
    required this.currentItem,
    required this.selectedVisualization,
    required this.onVisualizationChanged,
    required this.onOptionCorrectChanged,
    required this.onOptionTextChanged,
    required this.onOptionRemoved,
    required this.onAddOption,
    required this.quizId,
    required this.questionId,
  }) : super(key: key);

  @override
  State<RightPanel> createState() => _RightPanelState();
}

class _RightPanelState extends State<RightPanel> {
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _debounce(VoidCallback callback) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), callback);
  }

  Future<void> _updateOptionInFirestore(int index, String text, bool isCorrect) async {
    try {
      final responsesSnapshot = await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(widget.quizId)
          .collection('questions')
          .doc(widget.questionId)
          .collection('reponses')
          .get();

      if (index < responsesSnapshot.docs.length) {
        await responsesSnapshot.docs[index].reference.update({
          'reponse': text,
          'estCorrecte': isCorrect,
        });
      }
    } catch (e) {
      print('Error updating option: $e');
    }
  }

  Future<void> _addOptionToFirestore(BuildContext context) async {
    try {
      await FirebaseFirestore.instance
          .collection('quizzes')
          .doc(widget.quizId)
          .collection('questions')
          .doc(widget.questionId)
          .collection('reponses')
          .add({
            'reponse': 'New Option',
            'estCorrecte': false,
          });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add option: ${e.toString()}')),
      );
    }
  }

  Widget _buildRightPanelHeader() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Icon(Icons.arrow_back),
          const SizedBox(width: 16),
          const Text('Edit options', style: TextStyle(fontWeight: FontWeight.bold)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildVisualizationTypeSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Visualization type', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          _buildVisualizationTypeButtons(),
        ],
      ),
    );
  }

  Widget _buildOptionsSection(BuildContext context) {
    final bool canAddMoreOptions = widget.currentItem['options'].length < 4;
    
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Options', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 16),
          ...(List<String>.from(widget.currentItem['options'])).asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Checkbox(
                    value: widget.currentItem['correctOption'][index],
                    onChanged: (value) {
                      widget.onOptionCorrectChanged(index, value);
                      _updateOptionInFirestore(index, option, value ?? false);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: option,
                      onChanged: (value) {
                        widget.onOptionTextChanged(index, value);
                        _debounce(() => _updateOptionInFirestore(index, value, widget.currentItem['correctOption'][index]));
                      },
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red, size: 18),
                    onPressed: () => widget.onOptionRemoved(index),
                  ),
                ],
              ),
            );
          }).toList(),
          const SizedBox(height: 8),
          if (canAddMoreOptions) _buildAddOptionButton(context),
          if (!canAddMoreOptions) 
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text(
                'Maximum 4 options reached',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAddOptionButton(BuildContext context) {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () {
          if (widget.currentItem['options'].length < 4) {
            widget.onAddOption();
            _addOptionToFirestore(context);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Maximum 4 options allowed')),
            );
          }
        },
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Add option'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey.shade200,
          foregroundColor: Colors.black,
        ),
      ),
    );
  }

  Widget _buildVisualizationTypeButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          onPressed: () => widget.onVisualizationChanged(0),
          icon: const Icon(Icons.bar_chart),
          style: IconButton.styleFrom(
            backgroundColor: widget.selectedVisualization == 0 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        IconButton(
          onPressed: () => widget.onVisualizationChanged(1),
          icon: const Icon(Icons.pie_chart),
          style: IconButton.styleFrom(
            backgroundColor: widget.selectedVisualization == 1 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        IconButton(
          onPressed: () => widget.onVisualizationChanged(2),
          icon: const Icon(Icons.donut_large),
          style: IconButton.styleFrom(
            backgroundColor: widget.selectedVisualization == 2 ? Colors.blue[100] : Colors.grey.shade100,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentItem['type'] != 'question' || widget.currentItem['options'] == null) {
      return Container(
        width: 250,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(-2, 0),
            ),
          ],
        ),
        child: const Center(
          child: Text(
            'Leaderboard settings\ncan be added here',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    
    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(-2, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRightPanelHeader(),
          const Divider(),
          _buildVisualizationTypeSection(),
          const Divider(),
          _buildOptionsSection(context),
        ],
      ),
    );
  }
}

class VotesLegend extends StatelessWidget {
  final Map<String, dynamic> question;

  const VotesLegend({
    Key? key,
    required this.question,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final options = (question['options'] as List).map((e) => e.toString()).toList();
    final votes = (question['votes'] as List<int>).cast<int>();

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: options.asMap().entries.map((entry) {
        final index = entry.key;
        final option = entry.value;
        final voteCount = votes[index];
        final colors = [Colors.red, Colors.blue, Colors.green, Colors.yellow];
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors[index % colors.length],
              ),
            ),
            const SizedBox(width: 8),
            Text('$option: $voteCount votes'),
          ],
        );
      }).toList(),
    );
  }
}

class QuestionCard extends StatelessWidget {
  final String questionText;

  const QuestionCard({
    Key? key,
    required this.questionText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Text(
          questionText,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}