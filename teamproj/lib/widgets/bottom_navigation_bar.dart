import 'package:flutter/material.dart';
import 'package:teamproj/screens/project_screen.dart';
import 'package:teamproj/screens/notes_screen.dart';
import 'package:teamproj/screens/home_screen.dart';
import 'package:teamproj/screens/timer_screen.dart';
import 'package:teamproj/screens/calendar_screen.dart';
import 'package:provider/src/provider.dart';
import 'package:teamproj/services/event_management.dart';
import 'package:teamproj/services/note_management.dart';
import 'package:teamproj/services/project_service.dart';
import 'package:teamproj/services/task_service.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  const CustomBottomNavigationBar({super.key, required this.currentIndex});

  void _onItemTapped(BuildContext context, int index) {
    if (index == currentIndex) return; // Prevent reloading the current screen

    switch (index) {
      case 0:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProjectScreen()),
        );
        break;
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NotesScreen(
              notesRepository: context.read<NotesRepository>(),
            ),
          ),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => TimerScreen()),
        );
        break;
      case 4:
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => CalendarScreen(
                    eventsRepository: context.read<EventsRepository>(),
                    tasksRepository: context.read<TasksRepository>(),
                    projectRepository: context.read<ProjectRepository>(),
                  )),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: currentIndex,
      onTap: (index) => _onItemTapped(context, index),
      showSelectedLabels: false,
      showUnselectedLabels: false,
      iconSize: 25, // Set the icon size to match your home page
      selectedItemColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white // White icon in dark mode
          : Colors.black, // Black icon in light mode
      unselectedItemColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white70 // Lighter white for unselected items in dark mode
          : Colors.black45, // Darker color for unselected items in light mode
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.lightBlue // Blue background for dark mode
          : Colors.blue, // Light blue background for light mode

      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.work),
          label: '',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.note_alt),
          label: '',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: '',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.timer),
          label: '',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.calendar_month),
          label: '',
        ),
      ],
    );
  }
}
