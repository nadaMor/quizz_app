import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:quizz_app/services/auth_service.dart';

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    final String userEmail = FirebaseAuth.instance.currentUser?.email ?? "Unknown";

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, userEmail),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _buildQuizGrid()),
                  _buildNotificationPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Header with logo, search, profile
  // Header with logo, search, profile
Widget _buildHeader(BuildContext context, String email) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        // Logo image
        Image.asset(
          'assets/mentimeter_logo.png',
          height: 50,
        ),
        const SizedBox(width: 50),

        // Search bar with fixed width
        Container(
          width: 500, // smaller width
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const TextField(
            decoration: InputDecoration(
              hintText: 'Search...',
              border: InputBorder.none,
              icon: Icon(Icons.search),
            ),
          ),
        ),

        const Spacer(),

        // Notification bell
        IconButton(
          icon: const Icon(Icons.notifications_none),
          onPressed: () {},
        ),

        // Profile icon with dropdown
        DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            icon: CircleAvatar(
              backgroundColor: Colors.grey[200],
              child: const Icon(Icons.person),
            ),
              
            items: [
              DropdownMenuItem(
                value: 'profile',
                child: Text('name'),
              ),
              const DropdownMenuItem(
                value: 'logout',
                child: Text('Log Out'),
              ),
            ],
            onChanged: (value) async {
              if (value == 'logout') {
                await AuthService().signout(context: context);
              }
            },
          ),
        ),
      ],
    ),
  );
}


  // Quiz Grid
  Widget _buildQuizGrid() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
        children: List.generate(6, (index) => _quizCard(index + 1)),
      ),
    );
  }

  // Each Quiz Card
  Widget _quizCard(int index) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF6F6F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Image.asset('assets/quizz.jpg', fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Quiz $index", style: const TextStyle(fontWeight: FontWeight.w600)),
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () {
                    // Show menu
                  },
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Notification Panel
  Widget _buildNotificationPanel() {
    return Container(
      width: 250,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: Colors.grey)),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text("Notifications", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          _NotificationTile(name: 'Patrick', message: 'has joined "Quiz 1".'),
          _NotificationTile(name: 'Patrick', message: 'has joined "Quiz 2".'),
          _NotificationTile(name: 'Patrick', message: 'has joined "Quiz 3".'),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final String name;
  final String message;

  const _NotificationTile({
    required this.name,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.person)),
      title: Text('$name $message'),
    );
  }
}
