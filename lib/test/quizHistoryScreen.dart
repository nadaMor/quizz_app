import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quizz_app/test/quizzService.dart';
import 'package:intl/intl.dart';

class QuizHistoryScreen extends StatefulWidget {
  final String quizId;
  final String quizTitle;
  
  const QuizHistoryScreen({
    Key? key,
    required this.quizId,
    required this.quizTitle,
  }) : super(key: key);
  
  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  final QuizService _quizService = QuizService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _sessionHistory = [];
  String? _expandedSessionId;

  @override
  void initState() {
    super.initState();
    _loadSessionHistory();
  }

  Future<void> _loadSessionHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load historical sessions and leaderboards
      final history = await _quizService.getQuizLeaderboardHistory(widget.quizId);
      
      setState(() {
        _sessionHistory = history;
        _isLoading = false;
      });
    } catch (error) {
      print('Error loading session history: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load quiz history: $error'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown date';
    
    final dateTime = timestamp.toDate();
    return DateFormat('MMM d, yyyy - h:mm a').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz History: ${widget.quizTitle}'),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _buildHistoryList(),
    );
  }

  Widget _buildHistoryList() {
    if (_sessionHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No quiz sessions yet',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Past quiz sessions will appear here',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _sessionHistory.length,
      itemBuilder: (context, index) {
        final session = _sessionHistory[index];
        final sessionId = session['sessionId'];
        final timestamp = session['timestamp'] as Timestamp?;
        final leaderboard = (session['leaderboard'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        final sessionCode = session['sessionCode'] as String? ?? 'Unknown';
        
        return Card(
          margin: EdgeInsets.only(bottom: 16),
          child: ExpansionTile(
            title: Text(
              'Session: $sessionCode',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${_formatDate(timestamp)} • ${leaderboard.length} participants',
              style: TextStyle(fontSize: 12),
            ),
            leading: CircleAvatar(
              backgroundColor: Colors.blue,
              child: Icon(Icons.emoji_events, color: Colors.white),
            ),
            initiallyExpanded: _expandedSessionId == sessionId,
            onExpansionChanged: (isExpanded) {
              setState(() {
                _expandedSessionId = isExpanded ? sessionId : null;
              });
            },
            children: [
              // Leaderboard
              _buildLeaderboard(leaderboard),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLeaderboard(List<Map<String, dynamic>> leaderboard) {
    // Sort by rank/score if not already sorted
    leaderboard.sort((a, b) {
      final rankA = a['classement'] ?? 999;
      final rankB = b['classement'] ?? 999;
      return rankA.compareTo(rankB);
    });

    return Container(
      padding: EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Leaderboard',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Text(
                    'Rank',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Player',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Score',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
          Divider(),
          if (leaderboard.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Text('No participants data available'),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: leaderboard.length,
              itemBuilder: (context, index) {
                final participant = leaderboard[index];
                final rank = participant['classement'] ?? (index + 1);
                final name = participant['nom'] ?? 'Unknown';
                final score = participant['score'] ?? 0;
                
                // Different styles for top 3
                final bool isTopThree = rank <= 3;
                final Color? rankColor = rank == 1 
                  ? Colors.amber 
                  : rank == 2 
                    ? Colors.blueGrey.shade300 
                    : rank == 3 
                      ? Colors.brown.shade300 
                      : null;
                
                return Container(
                  padding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  color: index % 2 == 0 ? Colors.grey.withOpacity(0.1) : null,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: isTopThree 
                          ? CircleAvatar(
                              radius: 12,
                              backgroundColor: rankColor,
                              child: Text(
                                '$rank',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : Text('$rank'),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          name,
                          style: TextStyle(
                            fontWeight: isTopThree ? FontWeight.bold : null,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          score.toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isTopThree ? rankColor : null,
                          ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}