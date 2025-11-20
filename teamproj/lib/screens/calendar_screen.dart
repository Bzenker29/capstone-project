import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:teamproj/models/event.dart';
import 'package:teamproj/models/task.dart';
import 'package:teamproj/models/project.dart';
import 'package:teamproj/services/event_management.dart';
import 'package:teamproj/services/project_service.dart';
import 'package:teamproj/services/task_service.dart';
import 'package:teamproj/widgets/bottom_navigation_bar.dart'; // Import the custom BottomNavigationBar
import 'package:teamproj/screens/task_details.dart';
import 'package:teamproj/screens/project_details.dart';
import 'holiday_utils.dart';
import '../widgets/themes.dart';

DateTime _selectedDay = DateTime.now();

class CalendarScreen extends StatelessWidget {
  final EventsRepository eventsRepository;
  final TasksRepository tasksRepository;
  final ProjectRepository projectRepository;

  const CalendarScreen(
      {super.key,
      required this.eventsRepository,
      required this.tasksRepository,
      required this.projectRepository});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => EventBloc(eventsRepository)..add(FetchsEvent()),
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.black
            : const Color(0xFFF2F2F2),
        appBar: AppBar(
          automaticallyImplyLeading: false, // Removes the back button
          title: const Text(
            'Calendar',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.lightBlue
              : Colors.blue,
        ),
        body: BlocBuilder<EventBloc, EventState>(
          builder: (context, eventState) {
            return BlocBuilder<TaskBloc, TaskState>(
              builder: (context, taskState) {
                return BlocBuilder<ProjectBloc, ProjectState>(
                  builder: (context, projectState) {
                    // Show a loading indicator while any of the data is being loaded
                    if (eventState is EventsLoading ||
                        taskState is TaskLoading ||
                        projectState is ProjectLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    // Handle the case where all data (events, tasks, projects) is successfully loaded
                    else if (eventState is EventsLoaded &&
                        taskState is TasksLoaded &&
                        projectState is ProjectsLoaded) {
                      // Automatically delete past events after the widget is built
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _deletePastEvents(context, eventState.events);
                      });

                      // Render the CalendarWidget with the loaded data
                      return CalendarWidget(
                        events: eventState.events, // List of events
                        tasks: taskState.tasks, // List of tasks
                        projects: projectState.projects, // List of projects

                        // Callback for editing an event
                        onEditEvents: (event) async {
                          final updatedEvent = await showDialog<Event>(
                            context: context,
                            builder: (context) =>
                                EventDetailsDialog(event: event),
                          );
                          if (updatedEvent != null) {
                            context.read<EventBloc>().add(UpdateEvent(
                                updatedEvent)); // Dispatch update event action
                          }
                        },

                        // Callback for deleting an event
                        onDeleteEvents: (eventId) {
                          context.read<EventBloc>().add(DeleteEvent(
                              eventId)); // Dispatch delete event action
                        },

                        // Callback for editing a task
                        onEditTasks: (task) async {
                          final updatedTask = await showDialog<Task>(
                            context: context,
                            builder: (context) => TaskDetailsScreen(task: task),
                          );
                          if (updatedTask != null) {
                            context.read<TaskBloc>().add(UpdateTask(
                                updatedTask)); // Dispatch update task action
                          }
                        },

                        // Callback for deleting a task
                        onDeleteTasks: (taskId) {
                          context.read<TaskBloc>().add(DeleteTask(
                              taskId)); // Dispatch delete task action
                        },

                        // Callback for editing a project
                        onEditProjects: (project) async {
                          final updatedProject = await showDialog<Project>(
                            context: context,
                            builder: (context) =>
                                ProjectDetailsScreen(project: project),
                          );
                          if (updatedProject != null) {
                            context.read<ProjectBloc>().add(UpdateProject(
                                updatedProject)); // Dispatch update project action
                          }
                        },

                        // Callback for deleting a project
                        onDeleteProjects: (projectId) {
                          context.read<ProjectBloc>().add(DeleteProject(
                              projectId)); // Dispatch delete project action
                        },
                      );
                    }
                    // Handle the case where there is an error in loading events
                    else if (eventState is EventsError) {
                      return Center(
                          child: Text(
                              eventState.error)); // Display the error message
                    }
                    // Handle the case where no data is available
                    else {
                      return const Center(child: Text('No events available.'));
                    }
                  },
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          // Add event button
          onPressed: () async {
            final List<Event>? newEvents = await showDialog<List<Event>>(
              context: context,
              builder: (context) => EventDetailsDialog(
                event: Event(id: '', title: '', date: _selectedDay),
              ),
            );
            if (newEvents != null && newEvents.isNotEmpty) {
              for (var event in newEvents) {
                context.read<EventBloc>().add(AddEvent(event));
              }
            }
          },
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.lightBlue
              : Colors.blue,
          child: const Icon(
            Icons.add,
            color: Colors.black,
          ),
        ),

        bottomNavigationBar: const CustomBottomNavigationBar(
            currentIndex: 4), // Use the custom BottomNavigationBar
      ),
    );
  }

  void _deletePastEvents(BuildContext context, List<Event> events) {
    // Delete past events to save space
    DateTime now = DateTime.now();
    for (var event in events) {
      if (!event.isRecurring &&
          event.date.isBefore(DateTime(now.year, now.month, now.day))) {
        context.read<EventBloc>().add(DeleteEvent(event.id));
      }
    }
  }
}

class CalendarWidget extends StatefulWidget {
  final List<Event> events;
  final List<Task> tasks;
  final List<Project> projects;
  final Function(Event) onEditEvents;
  final Function(String) onDeleteEvents;
  final Function(Task) onEditTasks;
  final Function(String) onDeleteTasks;
  final Function(Project) onEditProjects;
  final Function(String) onDeleteProjects;

  const CalendarWidget({
    super.key,
    required this.events,
    required this.tasks,
    required this.projects,
    required this.onEditEvents,
    required this.onDeleteEvents,
    required this.onEditTasks,
    required this.onDeleteTasks,
    required this.onEditProjects,
    required this.onDeleteProjects,
  });

  @override
  _CalendarWidgetState createState() => _CalendarWidgetState();
}

class _CalendarWidgetState extends State<CalendarWidget> {
  DateTime _focusedDay = DateTime.now();
  Map<DateTime, List<Event>> _events = {};
  Map<DateTime, List<Task>> _tasks = {};
  Map<DateTime, List<Project>> _projects = {};
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _selectedDay = isSameDay(_selectedDay, DateTime.now())
        ? DateTime(_focusedDay.year, _focusedDay.month, _focusedDay.day)
        : _selectedDay; // Initialize selected day based on conditions
    // Group events, tasks, and projects, then merge in national holidays.
    _events = _addNationalHolidays(_groupEventsByDate(widget.events));
    _tasks = _groupTasksByDate(widget.tasks);
    _projects = _groupProjectsByDate(widget.projects);
  }

  @override
  void didUpdateWidget(CalendarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.events != widget.events) {
      setState(() {
        _events = _addNationalHolidays(_groupEventsByDate(widget.events));
      });
    }
    if (oldWidget.tasks != widget.tasks) {
      setState(() {
        _tasks = _groupTasksByDate(widget.tasks);
      });
    }
    if (oldWidget.projects != widget.projects) {
      setState(() {
        _projects = _groupProjectsByDate(widget.projects);
      });
    }
  }

  Map<DateTime, List<Event>> _groupEventsByDate(List<Event> events) {
    final Map<DateTime, List<Event>> data = {};
    for (var event in events) {
      final date = DateTime(event.date.year, event.date.month, event.date.day);
      if (data[date] == null) {
        data[date] = [];
      }
      data[date]!.add(event);
    }
    return data;
  }

  Map<DateTime, List<Task>> _groupTasksByDate(List<Task> tasks) {
    final Map<DateTime, List<Task>> data = {};
    for (var task in tasks) {
      final date =
          DateTime(task.dueDate.year, task.dueDate.month, task.dueDate.day);
      if (data[date] == null) {
        data[date] = [];
      }
      data[date]!.add(task);
    }
    return data;
  }

  Map<DateTime, List<Project>> _groupProjectsByDate(List<Project> projects) {
    final Map<DateTime, List<Project>> data = {};
    for (var project in projects) {
      final date = DateTime(
          project.deadline.year, project.deadline.month, project.deadline.day);
      if (data[date] == null) {
        data[date] = [];
      }
      data[date]!.add(project);
    }
    return data;
  }

  // Merge in national holidays into the events map.
  Map<DateTime, List<Event>> _addNationalHolidays(
      Map<DateTime, List<Event>> events) {
    final int currentYear = DateTime.now().year;
    final List<Event> holidays = HolidayUtils.getNationalHolidays(currentYear);

    for (final holiday in holidays) {
      final date =
          DateTime(holiday.date.year, holiday.date.month, holiday.date.day);

      // Create a new Event with isHoliday set to true
      final holidayEvent = Event(
        id: holiday.id,
        title: holiday.title,
        date: holiday.date,
        isHoliday: true, // 👈 Mark it as a holiday
      );

      events[date] = events[date] ?? [];
      events[date]!.add(holidayEvent);
    }

    return events;
  }

  // Function to update an existing event
  void _updateEvent(Event event) {
    showDialog(
      context: context,
      builder: (context) {
        // Controllers and variables for managing event details
        TextEditingController eventController =
            TextEditingController(text: event.title);
        DateTime selectedDay = event.date;
        TimeOfDay selectedTime = TimeOfDay.fromDateTime(event.date);
        bool isRecurring = event.isRecurring;
        Set<String> selectedDays = Set.from(event.recurringDays);
        DateTime? endDate = event.endDate;

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            // Function to select a date (start or end date)
            Future<void> selectDate(
                BuildContext context, bool isEndDate) async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: isEndDate ? (endDate ?? selectedDay) : selectedDay,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      textButtonTheme: TextButtonThemeData(
                        style: TextButton.styleFrom(
                          foregroundColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white
                                  : Colors.black,
                        ),
                      ),
                      dialogTheme: DialogThemeData(
                          backgroundColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.black
                                  : Colors.white),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setStateDialog(() {
                  if (isEndDate) {
                    endDate = picked;
                  } else {
                    selectedDay = picked;
                  }
                });
              }
            }

            // Function to select a time for the event
            Future<void> selectTime(BuildContext context) async {
              final TimeOfDay? picked = await showTimePicker(
                context: context,
                initialTime: selectedTime,
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      textButtonTheme: TextButtonThemeData(
                        style: TextButton.styleFrom(
                          foregroundColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white
                                  : Colors.black,
                        ),
                      ),
                      dialogTheme: DialogThemeData(
                          backgroundColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.black
                                  : Colors.white),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setStateDialog(() {
                  selectedTime = picked;
                });
              }
            }

            return AlertDialog(
              title: const Text('Update Event'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Text field for event name
                    TextField(
                      controller: eventController,
                      decoration: const InputDecoration(
                        hintText: 'Enter event name',
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Row to display and select the event date
                    Row(
                      children: [
                        Text(
                            'Date: ${DateFormat('yyyy-MM-dd').format(selectedDay)}'),
                        IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () => selectDate(context, false),
                        ),
                      ],
                    ),
                    // Row to display and select the event time
                    Row(
                      children: [
                        Text('Time: ${selectedTime.format(context)}'),
                        IconButton(
                          icon: const Icon(Icons.access_time),
                          onPressed: () => selectTime(context),
                        ),
                      ],
                    ),
                    // Toggle for recurring event
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Recurring event?"),
                        Switch(
                          value: isRecurring,
                          onChanged: (bool value) {
                            setStateDialog(() {
                              isRecurring = value;
                              if (!isRecurring) endDate = null;
                            });
                          },
                        ),
                      ],
                    ),
                    // Additional options for recurring events
                    if (isRecurring)
                      Column(
                        children: [
                          // Row to display and select the end date for recurring events
                          Row(
                            children: [
                              Text(
                                  'End Date: ${endDate != null ? DateFormat('yyyy-MM-dd').format(endDate!) : "Not set"}'),
                              IconButton(
                                icon: const Icon(Icons.calendar_today),
                                onPressed: () => selectDate(context, true),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text('Repeat:'),
                          const SizedBox(height: 8),
                          // Buttons for selecting recurring days
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              {'Sunday': 'Sun'},
                              {'Monday': 'Mon'},
                              {'Tuesday': 'Tue'},
                              {'Wednesday': 'Wed'},
                              {'Thursday': 'Thu'},
                              {'Friday': 'Fri'},
                              {'Saturday': 'Sat'}
                            ].map((Map<String, String> dayMap) {
                              String fullDay = dayMap.keys.first;
                              String shortDay = dayMap.values.first;

                              return TextButton(
                                onPressed: () {
                                  setStateDialog(() {
                                    if (selectedDays.contains(fullDay)) {
                                      selectedDays.remove(fullDay);
                                    } else {
                                      selectedDays.add(fullDay);
                                    }
                                  });
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  minimumSize: const Size(40, 30),
                                  backgroundColor:
                                      selectedDays.contains(fullDay)
                                          ? Colors.blue
                                          : Colors.grey[300],
                                  foregroundColor:
                                      selectedDays.contains(fullDay)
                                          ? Colors.white
                                          : Colors.black,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6)),
                                ),
                                child: Text(shortDay,
                                    style: const TextStyle(fontSize: 14)),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              actions: [
                // Cancel button
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                ),
                // Update button
                TextButton(
                  onPressed: () {
                    final eventName = eventController.text.trim();
                    if (eventName.isNotEmpty) {
                      // Create updated event object
                      final updatedEvent = Event(
                        id: event.id,
                        title: eventName,
                        date: DateTime(
                          selectedDay.year,
                          selectedDay.month,
                          selectedDay.day,
                          selectedTime.hour,
                          selectedTime.minute,
                        ),
                        isRecurring: isRecurring,
                        recurringDays: selectedDays,
                        endDate: endDate,
                      );
                      setState(() {
                        // Find the original date the event is stored under
                        DateTime? originalDate;

                        _events.forEach((date, eventsList) {
                          for (var e in eventsList) {
                            if (e.id == event.id) {
                              originalDate = date;
                            }
                          }
                        });

                        // Update the event in the local map
                        if (originalDate != null) {
                          _events[originalDate!] = _events[originalDate!]!
                              .map((e) => e.id == event.id ? updatedEvent : e)
                              .toList();
                        }
                      });

                      // Dispatch the update event action to the Bloc
                      context.read<EventBloc>().add(UpdateEvent(updatedEvent));

                      Navigator.pop(context);
                    }
                  },
                  child: Text(
                    'Update',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _deleteEvent(Event event) {
    setState(() {
      _events[event.date]?.remove(event);
    });

    // Delete the event using EventBloc
    context.read<EventBloc>().add(DeleteEvent(event.id));
  }

  List<Event> getEventsForDay(
      // Get events for a specific day
      DateTime selectedDay,
      Map<DateTime, List<Event>> events) {
    final List<Event> matchingEvents = [];

    // Get the name of the selected day (e.g., "Monday") and convert it to lowercase for comparison
    final selectedDayName =
        DateFormat('EEEE').format(selectedDay).toLowerCase();

    // Iterate through the map of events grouped by date
    events.forEach((date, eventsList) {
      for (var event in eventsList) {
        // Normalize the selected day and event date to ignore time differences
        final normalizedSelected =
            DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
        final normalizedEvent =
            DateTime(event.date.year, event.date.month, event.date.day);

        // Check if the event is not recurring
        if (!event.isRecurring) {
          // Add the event if it matches the selected day
          if (isSameDay(normalizedSelected, normalizedEvent)) {
            matchingEvents.add(event);
          }
        } else {
          // For recurring events, check if the selected day falls within the recurrence range
          final startsBeforeOrOn =
              normalizedSelected.isAtSameMomentAs(normalizedEvent) ||
                  normalizedSelected.isAfter(normalizedEvent);
          final endsAfterOrOn = event.endDate == null ||
              normalizedSelected.isBefore(event.endDate!) ||
              normalizedSelected.isAtSameMomentAs(event.endDate!);

          // Normalize the recurring days of the event (e.g., ["Monday", "Tuesday"] -> ["monday", "tuesday"])
          final recurringDaysNormalized =
              event.recurringDays.map((e) => e.toLowerCase()).toList();

          // Check if the selected day matches the recurring pattern
          final matchesRecurringPattern =
              recurringDaysNormalized.contains(selectedDayName);

          // Add the event if it matches the selected day or falls within the recurring range
          if ((isSameDay(normalizedSelected, normalizedEvent)) ||
              (startsBeforeOrOn && endsAfterOrOn && matchesRecurringPattern)) {
            matchingEvents.add(event);
          }
        }
      }
    });

    return matchingEvents;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Calendar widget
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1), // Earliest date in the calendar
            lastDay: DateTime.utc(2030, 12, 31), // Latest date in the calendar
            focusedDay: _focusedDay, // Currently focused day
            selectedDayPredicate: (day) =>
                isSameDay(_selectedDay, day), // Highlight selected day
            calendarFormat:
                _calendarFormat, // Current calendar format (month, week, etc.)
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format; // Update calendar format
              });
            },
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = DateTime(selectedDay.year, selectedDay.month,
                    selectedDay.day); // Update selected day
                _focusedDay = focusedDay; // Update focused day
              });
            },
            eventLoader: (day) {
              // Load events, tasks, and projects for the selected day
              final normalizedDay = DateTime(day.year, day.month, day.day);
              final dayName = DateFormat('EEEE').format(normalizedDay);

              // Get non-recurring events for the exact date
              final nonRecurringEvents = _events.values.expand((eventList) {
                return eventList.where((event) =>
                    event.date.year == normalizedDay.year &&
                    event.date.month == normalizedDay.month &&
                    event.date.day == normalizedDay.day);
              }).toList();

              // Get recurring events that match the selected day
              // Extract recurring events from the events map
              final recurringEvents = _events.values.expand((eventList) {
                // Iterate through each list of events
                return eventList.where((event) {
                  // Skip non-recurring events
                  if (!event.isRecurring) return false;

                  // Check if the selected day is on or after the event's start date
                  final startsBeforeOrOn =
                      normalizedDay.isAtSameMomentAs(event.date) ||
                          normalizedDay.isAfter(event.date);

                  // Check if the selected day is before or on the event's end date (if it exists)
                  final endsAfterOrOn = event.endDate == null ||
                      normalizedDay.isBefore(event.endDate!) ||
                      normalizedDay.isAtSameMomentAs(event.endDate!);

                  // Normalize the selected day's name (e.g., "Monday" -> "monday")
                  final normalizedDayName = dayName.toLowerCase();

                  // Normalize the recurring days of the event (e.g., ["Monday", "Tuesday"] -> ["monday", "tuesday"])
                  final normalizedRecurringDays =
                      event.recurringDays.map((e) => e.toLowerCase()).toList();

                  // Return true if the selected day matches the recurring pattern
                  return startsBeforeOrOn &&
                      endsAfterOrOn &&
                      normalizedRecurringDays.contains(normalizedDayName);
                });
              }).toList(); // Convert the filtered events into a list

              // Get tasks and projects for the selected day
              final tasksForDay = _tasks[normalizedDay] ?? [];
              final projectsForDay = _projects[normalizedDay] ?? [];

              // Combine all items (events, tasks, projects)
              final combinedItems = [
                ...nonRecurringEvents,
                ...recurringEvents,
                ...tasksForDay,
                ...projectsForDay,
              ];

              // Limit the number of items displayed in the calendar
              if (combinedItems.length > 4) {
                return combinedItems.sublist(0, 3)..add('+');
              }
              return combinedItems;
            },
            calendarBuilders: CalendarBuilders(
              // Customize markers for events, tasks, and projects
              markerBuilder: (context, date, events) {
                if (events.isEmpty) return const SizedBox();
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: events.map((event) {
                    if (event is Event) {
                      return Container(
                        width: 7.0,
                        height: 7.0,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: const BoxDecoration(
                          color: Colors.blue, // Blue for events
                          shape: BoxShape.circle,
                        ),
                      );
                    } else if (event is Task) {
                      return Container(
                        width: 7.0,
                        height: 7.0,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: const BoxDecoration(
                          color: Colors.green, // Green for tasks
                          shape: BoxShape.circle,
                        ),
                      );
                    } else if (event is Project) {
                      return Container(
                        width: 7.0,
                        height: 7.0,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: const BoxDecoration(
                          color: Colors.orange, // Orange for projects
                          shape: BoxShape.circle,
                        ),
                      );
                    } else {
                      return SizedBox(
                        width: 15.0,
                        height: 15.0,
                        child: Icon(
                          Icons.add_outlined,
                          size: 15.0,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black,
                        ),
                      );
                    }
                  }).toList(),
                );
              },
            ),
            calendarStyle: const CalendarStyle(
              // Customize calendar style (e.g., colors for today and selected day)
              todayDecoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        // Display events, tasks, and projects for the selected day
        Expanded(
          child: Builder(
            builder: (context) {
              final matchingEvents = getEventsForDay(_selectedDay, _events);
              final matchingTasks = _tasks[_selectedDay] ?? [];
              final matchingProjects = _projects[_selectedDay] ?? [];

              final hasAnything = matchingEvents.isNotEmpty ||
                  matchingTasks.isNotEmpty ||
                  matchingProjects.isNotEmpty;

              if (!hasAnything) {
                // Show a placeholder if there are no items for the selected day
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 120,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          image: const DecorationImage(
                            image: AssetImage('assets/calendar.png'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Builder(
                        builder: (context) {
                          final isDark =
                              Theme.of(context).brightness == Brightness.dark;
                          final bubbleColor =
                              isDark ? const Color(0xFF2C2C2C) : Colors.white;
                          final textColor =
                              isDark ? Colors.white : Colors.black;

                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: bubbleColor,
                              border: Border.all(color: Colors.grey.shade400),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              'No events on ${DateFormat('MMMM d, yyyy').format(_selectedDay)}\nAdd some below!',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              }
              // Display a list of events, tasks, and projects
              return ListView(
                children: [
                  if (matchingEvents.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        'Events',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  // Iterate through the list of matching events and create a dismissible widget for each
                  ...matchingEvents.map((event) => Dismissible(
                        key: Key(event.id), // Unique key for each event
                        background: event.isHoliday
                            ? null // No background for holidays
                            : Container(
                                color:
                                    Colors.red, // Background for delete action
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.only(left: 16),
                                child: const Icon(Icons.delete,
                                    color: Colors.white), // Delete icon
                              ),
                        secondaryBackground: event.isHoliday
                            ? null // No background for holidays
                            : Container(
                                color:
                                    Colors.blue, // Background for edit action
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 16),
                                child: const Icon(Icons.edit,
                                    color: Colors.white), // Edit icon
                              ),
                        confirmDismiss: event.isHoliday
                            ? (direction) async {
                                // Prevent editing or deleting holidays
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Editing holidays is not allowed.'),
                                  ),
                                );
                                return false; // Do not allow dismissal
                              }
                            : (direction) async {
                                if (direction == DismissDirection.startToEnd) {
                                  // Handle delete action
                                  final confirm =
                                      await _showDeleteConfirmation(context);
                                  if (confirm == true) _deleteEvent(event);
                                  return confirm; // Return confirmation result
                                } else if (direction ==
                                    DismissDirection.endToStart) {
                                  // Handle edit action
                                  _updateEvent(event);
                                  return false; // Do not dismiss after editing
                                }
                                return false; // Default to no dismissal
                              },
                        child: ListTile(
                          title: Text(event.title ?? 'No Title'), // Event title
                          subtitle: Text(event.isHoliday
                              ? DateFormat('yyyy-MM-dd')
                                  .format(event.date) // Format for holidays
                              : DateFormat('yyyy-MM-dd hh:mm a').format(DateTime(
                                  _selectedDay.year,
                                  _selectedDay.month,
                                  _selectedDay.day,
                                  event.date.hour,
                                  event.date
                                      .minute))), // Format for regular events
                          trailing: event.isHoliday
                              ? const Icon(Icons.lock,
                                  color: Colors.grey) // Lock icon for holidays
                              : const Icon(Icons
                                  .arrow_forward), // Arrow icon for regular events
                          onTap: event.isHoliday
                              ? () {
                                  // Prevent editing holidays
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Editing holidays is not allowed.'),
                                    ),
                                  );
                                }
                              : () => _updateEvent(event), // Edit event on tap
                        ),
                      )),
                  if (_tasks[_selectedDay]?.isNotEmpty ?? false)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        'Tasks',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ...(_tasks[_selectedDay]?.map((task) {
                        return Dismissible(
                          key: Key(
                              task.id.toString()), // Unique key for each item
                          direction: DismissDirection
                              .horizontal, // Swipe left or right
                          background: Container(
                            color: Colors.red, // Background for delete action
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child:
                                const Icon(Icons.delete, color: Colors.white),
                          ),
                          secondaryBackground: Container(
                            color: Colors.blue, // Background for edit action
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: const Icon(Icons.edit, color: Colors.white),
                          ),
                          confirmDismiss: (direction) async {
                            if (direction == DismissDirection.startToEnd) {
                              // Delete task
                              context.read<TaskBloc>().add(DeleteTask(task.id));
                              return true;
                            } else if (direction ==
                                DismissDirection.endToStart) {
                              // Edit task
                              final updatedTask = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      TaskDetailsScreen(task: task),
                                ),
                              );
                              if (updatedTask != null) {
                                context
                                    .read<TaskBloc>()
                                    .add(UpdateTask(updatedTask));
                              }
                              return false;
                            }
                            return false;
                          },
                          // List item for each task with checkbox
                          child: ListTile(
                            leading: Checkbox(
                              value: task.completed,
                              onChanged: (bool? newValue) {
                                setState(() {
                                  task.completed = newValue ?? false;
                                });
                                // Update the task in the Bloc
                                context.read<TaskBloc>().add(UpdateTask(task));
                              },
                            ),
                            title: Text(
                              task.title,
                              style: TextStyle(
                                decoration: task.completed
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            subtitle: Text(
                              "Due: ${DateFormat('yyyy-MM-dd').format(task.dueDate)}",
                            ),
                            trailing: const Icon(Icons.arrow_forward),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    TaskDetailsScreen(task: task),
                              ),
                            ),
                          ),
                        );
                      }).toList() ??
                      []),
                  if (_projects[_selectedDay]?.isNotEmpty ?? false)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        'Projects',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ...(_projects[_selectedDay]?.map((project) {
                        return Dismissible(
                          key: Key(project.id),
                          background: Container(
                            color: Colors.red, // Background for delete action
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 16),
                            child:
                                const Icon(Icons.delete, color: Colors.white),
                          ),
                          secondaryBackground: Container(
                            color: Colors.blue, // Background for edit action
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(Icons.edit, color: Colors.white),
                          ),
                          confirmDismiss: (direction) async {
                            if (direction == DismissDirection.startToEnd) {
                              // Confirm delete action
                              final confirmDelete =
                                  await _showDeleteConfirmation(context);
                              if (confirmDelete == true) {
                                context
                                    .read<ProjectBloc>()
                                    .add(DeleteProject(project.id));
                              }
                              return confirmDelete;
                            } else if (direction ==
                                DismissDirection.endToStart) {
                              // Edit project
                              final updatedProject = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      ProjectDetailsScreen(project: project),
                                ),
                              );
                              if (updatedProject != null) {
                                context
                                    .read<ProjectBloc>()
                                    .add(UpdateProject(updatedProject));
                              }
                              return false;
                            }
                            return false;
                          },
                          child: ListTile(
                            title: Text(project.name),
                            subtitle: Text(
                              "Due: ${DateFormat('yyyy-MM-dd').format(project.deadline)}",
                            ),
                            trailing: const Icon(Icons.arrow_forward),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    ProjectDetailsScreen(project: project),
                              ),
                            ),
                          ),
                        );
                      }).toList() ??
                      []),
                ],
              );
            },
          ),
        )
      ],
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) async {
    // Confirmation dialog for delete action
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text('Are you sure you want to delete this event?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Delete',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EventDetailsDialog extends StatefulWidget {
  final Event event;

  const EventDetailsDialog({super.key, required this.event});

  @override
  _EventDetailsDialogState createState() => _EventDetailsDialogState();
}

class _EventDetailsDialogState extends State<EventDetailsDialog> {
  late TextEditingController _titleController;
  late TimeOfDay _selectedTime;
  late DateTime _selectedDay;
  bool _isRecurring = false;
  DateTime? _endDate; // End date for recurring events
  final Set<String> _selectedDays = {}; // Stores selected days

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event.title);
    _selectedDay = widget.event.date;
    _selectedTime = TimeOfDay.fromDateTime(widget.event.date);
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
            ),
            dialogTheme: DialogThemeData(
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.black
                    : Colors.white),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedTime) {
      final now = DateTime.now();
      final selectedDateTime = DateTime(
        _selectedDay.year,
        _selectedDay.month,
        _selectedDay.day,
        picked.hour,
        picked.minute,
      );
      if (selectedDateTime.isAfter(now)) {
        setState(() {
          _selectedTime = picked;
          // print('Selected Time: $_selectedTime');
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot select a past time')),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context, bool isEndDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isEndDate ? (_endDate ?? _selectedDay) : _selectedDay,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              ),
            ),
            dialogTheme: DialogThemeData(
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.black
                    : Colors.white),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isEndDate) {
          _endDate = picked;
        } else {
          _selectedDay = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Event Details'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Date: ${DateFormat('yyyy-MM-dd').format(_selectedDay)}'),
              IconButton(
                icon: const Icon(Icons.calendar_today),
                onPressed: () => _selectDate(context, false),
              ),
            ],
          ),
          Row(
            children: [
              Text('Time: ${_selectedTime.format(context)}'),
              IconButton(
                icon: const Icon(Icons.access_time),
                onPressed: () => _selectTime(context),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Recurring event?"),
              Switch(
                value: _isRecurring,
                onChanged: (bool value) {
                  setState(() {
                    _isRecurring = value;
                    if (!_isRecurring) _endDate = null; // Reset end date
                  });
                },
              ),
            ],
          ),
          if (_isRecurring)
            Column(
              children: [
                Row(
                  children: [
                    Text(
                        'End Date: ${_endDate != null ? DateFormat('yyyy-MM-dd').format(_endDate!) : "Not set"}'),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () => _selectDate(context, true),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Repeat:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4, // Reduce spacing between buttons
                  runSpacing: 4, // Reduce spacing between rows
                  children: [
                    {'Sunday': 'Sun'},
                    {'Monday': 'Mon'},
                    {'Tuesday': 'Tue'},
                    {'Wednesday': 'Wed'},
                    {'Thursday': 'Thu'},
                    {'Friday': 'Fri'},
                    {'Saturday': 'Sat'}
                  ].map((Map<String, String> dayMap) {
                    String fullDay = dayMap.keys.first;
                    String shortDay = dayMap.values.first;

                    return TextButton(
                      onPressed: () {
                        setState(() {
                          if (_selectedDays.contains(fullDay)) {
                            _selectedDays.remove(fullDay);
                          } else {
                            _selectedDays.add(fullDay);
                          }
                        });
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4), // Smaller padding
                        minimumSize: const Size(40, 30), // Smaller button size
                        backgroundColor: _selectedDays.contains(fullDay)
                            ? Colors.blue
                            : Colors.grey[300],
                        foregroundColor: _selectedDays.contains(fullDay)
                            ? Colors.white
                            : Colors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(6)), // Rounded corners
                      ),
                      child: Text(shortDay,
                          style:
                              const TextStyle(fontSize: 14)), // Use short name
                    );
                  }).toList(),
                ),
              ],
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
          ),
        ),
        TextButton(
          onPressed: () {
            if (_titleController.text.isNotEmpty) {
              if (_isRecurring) {
                // List<Event> recurringEvents =
                //     _generateRecurringEvents(_selectedDays);
                // Navigator.of(context).pop(recurringEvents);
                final recurringEvent = Event(
                  id: widget.event.id.isEmpty
                      ? DateTime.now().toString()
                      : widget.event.id,
                  title: _titleController.text,
                  date: DateTime(
                    _selectedDay.year,
                    _selectedDay.month,
                    _selectedDay.day,
                    _selectedTime.hour,
                    _selectedTime.minute,
                  ),
                  isRecurring: true,
                  recurringDays: _selectedDays,
                  endDate: _endDate,
                );
                // Pass the recurring event to the previous screen
                // print(
                //     "Saving recurring event with days: ${recurringEvent.recurringDays} and is recurring: ${recurringEvent.isRecurring}");
                Navigator.of(context).pop([recurringEvent]);
              } else {
                final singleEvent = Event(
                  id: widget.event.id.isEmpty
                      ? DateTime.now().toString()
                      : widget.event.id,
                  title: _titleController.text,
                  date: DateTime(
                    _selectedDay.year,
                    _selectedDay.month,
                    _selectedDay.day,
                    _selectedTime.hour,
                    _selectedTime.minute,
                  ),
                );
                Navigator.of(context).pop([singleEvent]);
              }
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please fill all fields')),
              );
            }
          },
          child: Text('Save',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
              )),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }
}
