import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'questionCard.dart';
import 'leaderBoard.dart';

class MainContent extends StatelessWidget {
  final Map<String, dynamic> currentItem;
  final int selectedVisualization;
  final int selectedQuestionIndex;

  const MainContent({
    Key? key,
    required this.currentItem,
    required this.selectedVisualization,
    required this.selectedQuestionIndex,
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
            const Text('Join at url with code: 124368', 
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            _buildContentCard(),
            const SizedBox(height: 24),
            _buildVisualization(),
            const SizedBox(height: 16),
            _buildVotesLegend(),
          ],
        ),
      ),
    );
  }

  Widget _buildContentCard() {
    if (currentItem['type'] == 'leaderboard') {
      return LeaderboardCard(leaderboard: currentItem);
    }
    
    return QuestionCard(questionText: currentItem['text']);
  }

  Widget _buildVotesLegend() {
    if (currentItem['type'] != 'question') {
      return Container();
    }
    
    return VotesLegend(question: currentItem);
  }

  Widget _buildVisualization() {
    if (currentItem['type'] != 'question') {
      return Container(); // Return empty container for leaderboard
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
}