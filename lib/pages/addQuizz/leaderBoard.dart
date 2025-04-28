import 'package:flutter/material.dart';

class LeaderboardCard extends StatelessWidget {
  final Map<String, dynamic> leaderboard;

  const LeaderboardCard({
    Key? key,
    required this.leaderboard,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Find the highest score to calculate relative bar widths
    final entries = leaderboard['entries'] as List;
    final int maxScore = entries.fold(0, (max, entry) => 
        entry['score'] > max ? entry['score'] as int : max as int);
    
    // Define colors for each bar
    final List<Color> barColors = [
      Colors.indigo, // Purple for first place
      Colors.yellow, // Yellow for second place
      Colors.pink.shade200, // Pink for third place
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
            controller: TextEditingController(text: leaderboard['title']),
            onChanged: (value) {
              leaderboard['title'] = value;
              // Update Firestore here if needed
            },
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ...entries.asMap().entries.map<Widget>((mapEntry) {
            final int index = mapEntry.key;
            final entry = mapEntry.value;
            final score = entry['score'] as int;
            
            // Calculate bar width as percentage of max score
            final double barWidth = maxScore > 0 ? score / maxScore : 0;
            
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 65, // Fixed width for names
                        child: Text(
                          entry['name'],
                          style: const TextStyle(fontSize: 18),
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            // Background bar (full width)
                            Container(
                              height: 25,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            // Score bar (proportional width)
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
                        width: 70, // Fixed width for scores
                        child: Text(
                          '${entry['score']} pt',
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