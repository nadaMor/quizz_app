import 'package:flutter/material.dart';
import 'package:quizz_app/pages/addQuizz/quizz.dart';
import 'package:quizz_app/services/auth_service.dart';
import 'package:quizz_app/services/quizz_services.dart';

class Home extends StatefulWidget {
  final Map<String, dynamic> userData;
  const Home({super.key, required this.userData});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false; // Contrôle l'affichage de la barre de recherche

  void _handleLogout() async {
    await AuthService().signout(context: context);
  }

  late Future<List<Map<String, dynamic>>> _quizzesFuture;

  @override
  void initState() {
    super.initState();
    _quizzesFuture = QuizService().getQuizzesForCurrentAdmin();
  }


  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;
    final isDesktop = screenWidth >= 1200;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(kToolbarHeight),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.3),
                spreadRadius: 2,
                blurRadius: 5,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            scrolledUnderElevation: 0,
            title: Image.asset('assets/mentimeter_logo.png', height: 40),
            actions: [
              if (_isSearchVisible)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0),
                  child: Container(
                    width: isTablet ? 200 : 300,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search, color: Colors.grey),
                        hintText: 'Search...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {
                  setState(() {
                    _isSearchVisible = !_isSearchVisible; // Toggle la visibilité de la recherche
                  });
                },
              ),
              PopupMenuButton(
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
                          'patrick ', // User's name
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'has joined ',
                        ),
                         Text(
                          'Quiz 1',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  
                  const PopupMenuItem(
                    value: 'notification',
                    child: Row(
                      children: [
                        Icon(Icons.account_circle),
                        SizedBox(width: 10),
                        Text(
                          'patrick ', // User's name
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'has joined ',
                        ),
                         Text(
                          'Quiz 1',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              PopupMenuButton<String>(
                icon: const Icon(Icons.account_circle),
                offset: const Offset(-10, 45),
                color: Colors.white,
                onSelected: (value) {
                  if (value == 'logout') {
                    _handleLogout();
                  } else if (value == 'settings') {
                    // Future settings page
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'settings',
                    child: Row(
                      children: [
                        Icon(Icons.settings, size: 20, color: Colors.black),
                        SizedBox(width: 10),
                        Text('Account settings'),
                      ],
                    ),
                  ),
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
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 8 : (isTablet ? 16 : 24),
                vertical: isMobile ? 8 : 10,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Quizzes',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => QuizzPage(userData: widget.userData,)),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text(
                      'Add Quiz',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 8 : (isTablet ? 16 : 24)),
                child: _buildQuizGrid(isMobile, isTablet, isDesktop),
              ),
            ),
          ],
        ),
),

    );
  }

  Widget _buildQuizGrid(bool isMobile, bool isTablet, bool isDesktop) {
  int crossAxisCount = isMobile ? 2 : (isTablet ? 3 : 4);
  double gridSpacing = isMobile ? 10 : (isTablet ? 15 : 20);

  return FutureBuilder<List<Map<String, dynamic>>>(
    future: _quizzesFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }

      if (snapshot.hasError) {
        return Center(child: Text('Error: ${snapshot.error}'));
      }

      final quizzes = snapshot.data ?? [];

      if (quizzes.isEmpty) {
        return const Center(child: Text('No quizzes found.'));
      }

      return GridView.count(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: gridSpacing,
        mainAxisSpacing: gridSpacing,
        children: quizzes.map((quiz) => _quizCard(quiz)).toList(),
      );
    },
  );
}


  Widget _quizCard(Map<String, dynamic> quiz) {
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
        Expanded(child: Image.asset('assets/quizz.jpg', fit: BoxFit.cover)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                quiz['titre'] ?? "Untitled",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              PopupMenuButton(
                offset: const Offset(0, 40),
                color: Colors.white,
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'Share',
                    child: Row(
                      children: [
                        Icon(Icons.share, size: 20, color: Colors.black),
                        SizedBox(width: 10),
                        Text('Share'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'view results',
                    child: Row(
                      children: [
                        Icon(Icons.dashboard, size: 20, color: Colors.black),
                        SizedBox(width: 10),
                        Text('View results'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20, color: Colors.black),
                        SizedBox(width: 10),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 20, color: Colors.black),
                        SizedBox(width: 10),
                        Text('Delete'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

}
