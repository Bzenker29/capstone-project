
import 'package:flutter/material.dart';

class NoteClass {
  final String id;
  final String name;
  final Color color;
  final Color textColor;

  NoteClass({
    required this.id,
    required this.name,
    required this.color,
    required this.textColor, // Added textColor
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color.value,
      // Optionally, you can store text color as well
      'textColor': textColor.value,
    };
  }

  factory NoteClass.fromMap(Map<String, dynamic> map) {
    return NoteClass(
      id: map['id'],
      name: map['name'],
      color: Color(map['color']),
      // Retrieve textColor if stored
      textColor: Color(map['textColor']),
    );
  }
}

List<NoteClass> builtInClasses(BuildContext context) {
  return [
    NoteClass(
      id: 'personal',
      name: 'Personal',
      color: Colors.grey,
      textColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
    ),
    NoteClass(
      id: 'school',
      name: 'School',
      color: Colors.grey,
      textColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
    ),
    NoteClass(
      id: 'work',
      name: 'Work',
      color: Colors.grey,
      textColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
    ),
    NoteClass(
      id: 'other',
      name: 'Other',
      color: Colors.grey,
      textColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
    ),
  ];
}