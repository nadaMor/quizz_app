import 'package:flutter/material.dart';

class QuizzAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isSearchVisible;
  final TextEditingController searchController;
  final VoidCallback onSearchToggle;
  final VoidCallback onLogout;
  final String title;
  final bool isEditing;
  final TextEditingController? titleController;
  final Function(String)? onTitleChanged;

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
  }) : super(key: key);

   @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isTablet = screenWidth >= 600;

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
          if (isSearchVisible)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0),
              child: Container(
                width: isTablet ? 200 : 300,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: searchController,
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
            onPressed: onSearchToggle,
          ),
          _buildNotificationButton(),
          const SizedBox(width: 10),
          _buildProfileMenuButton(),
          const SizedBox(width: 16),
        ],
      ),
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
                'patrick ',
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