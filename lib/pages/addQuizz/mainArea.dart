import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'questionCard.dart';
import 'leaderBoard.dart';

class MainContent extends StatefulWidget {
  final Map<String, dynamic> currentItem;
  final int selectedVisualization;
  final int selectedQuestionIndex;
  final Function(String) onQuestionTextChanged;
  final Function(int) onTimeChanged;

  const MainContent({
    Key? key,
    required this.currentItem,
    required this.selectedVisualization,
    required this.selectedQuestionIndex,
    required this.onQuestionTextChanged,
    required this.onTimeChanged,
  }) : super(key: key);

  @override
  State<MainContent> createState() => _MainContentState();
}

class _MainContentState extends State<MainContent> {
  late final TextEditingController _questionController;
  late final TextEditingController _timeController;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController(
      text: widget.currentItem['text'] ?? widget.currentItem['question'] ?? '',
    );
    _timeController = TextEditingController(
      text: (widget.currentItem['temps'] ?? 30).toString(),
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MainContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentItem != oldWidget.currentItem) {
      _questionController.text = widget.currentItem['text'] ?? widget.currentItem['question'] ?? '';
      _timeController.text = (widget.currentItem['temps'] ?? 30).toString();
    }
  }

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
            controller: _timeController,
            keyboardType: TextInputType.number,
            onChanged: (value) {
              final time = int.tryParse(value) ?? 30;
              widget.onTimeChanged(time);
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
    if (widget.currentItem['type'] == 'leaderboard') {
      return LeaderboardCard(leaderboard: widget.currentItem);
    }

    // Default data if none provided (for testing)
    final options = widget.currentItem['options'] ?? ['A', 'B', 'C', 'D'];
    final votes = (widget.currentItem['votes'] as List?)?.cast<int>() ?? [10, 20, 15, 5];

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
            controller: _questionController,
            onChanged: widget.onQuestionTextChanged,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Enter question text',
            ),
          ),
          const SizedBox(height: 16),
          _buildVisualization(options: options, votes: votes),
          const SizedBox(height: 16),
          _buildVotesLegend(options: options, votes: votes),
        ],
      ),
    );
  }

  Widget _buildVisualization({required List<String> options, required List<int> votes}) {
    final maxVotes = votes.isNotEmpty ? votes.reduce((a, b) => a > b ? a : b) : 0;
    final colors = [Colors.red, Colors.blue, Colors.green, Colors.yellow];

    switch (widget.selectedVisualization) {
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
                      if (index >= 0 && index < options.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            options[index],
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }
                      return const Text('');
                    },
                    reservedSize: 40,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      return Text(value.toInt().toString());
                    },
                    reservedSize: 30,
                  ),
                ),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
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
                  showingTooltipIndicators: [0],
                );
              }).toList(),
            ),
          ),
        );

      case 1: // Pie chart
        final totalVotes = votes.isNotEmpty ? votes.reduce((a, b) => a + b) : 1;
        return SizedBox(
          height: 250,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 60,
              sections: votes.asMap().entries.map((entry) {
                final index = entry.key;
                final voteCount = entry.value;
                return PieChartSectionData(
                  color: colors[index % colors.length],
                  value: voteCount.toDouble(),
                  title: '${((voteCount / totalVotes) * 100).toStringAsFixed(1)}%',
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
                  title: '${options[index]}\n$voteCount',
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
        return Container(
          height: 250,
          child: const Center(child: Text('Select a visualization type')),
        );
    }
  }

  Widget _buildVotesLegend({required List<String> options, required List<int> votes}) {
    final colors = [Colors.red, Colors.blue, Colors.green, Colors.yellow];
    
    return Wrap(
      spacing: 20,
      runSpacing: 10,
      children: options.asMap().entries.map((entry) {
        final index = entry.key;
        final option = entry.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              color: colors[index % colors.length],
            ),
            const SizedBox(width: 8),
            Text('$option: ${votes[index]}'),
          ],
        );
      }).toList(),
    );
  }
}