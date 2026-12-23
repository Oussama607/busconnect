import 'package:app_pfe/screens/account_screen.dart';
import 'package:app_pfe/screens/home_screen.dart';
import 'package:app_pfe/screens/schedule_screen.dart';
import 'package:app_pfe/screens/tickets_screen.dart';
import 'package:flutter/material.dart';

class MainNavigator extends StatefulWidget {
  final int initialIndex;
  
  const MainNavigator({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  late int _selectedIndex;
  final List<Widget> _screens = [
    const HomeScreen(),
    const ScheduleScreen(),
    const TicketsScreen(),
    const AccountScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 5,
              spreadRadius: 1,
              offset: Offset(0, -2),
            ),
          ],
        ),
        height: 60 + bottomPadding,
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(0, "images/home.png", "Accueil", iconSize: 30),
            _buildNavItem(1, "images/horaires.png", "Horaires", iconSize: 40),
            _buildNavItem(2, "images/ticket.png", "Tickets"),
            _buildNavIconItem(3, Icons.person, "Compte"),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, String imagePath, String label, {double iconSize = 30}) {
    final isSelected = _selectedIndex == index;

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Container(
        width: 70,
        color: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              imagePath,
              width: iconSize,
              height: iconSize,
              color: isSelected ? const Color(0xFF1B0A9D) : Colors.black,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF1B0A9D) : Colors.black,
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavIconItem(int index, IconData icon, String label) {
    final isSelected = _selectedIndex == index;

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Container(
        width: 70,
        color: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 35, color: isSelected ? const Color(0xFF1B0A9D) : Colors.black),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF1B0A9D) : Colors.black,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}