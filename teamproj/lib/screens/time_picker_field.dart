import 'package:flutter/material.dart';

class TimePickerField extends StatelessWidget {
  final String label;
  final int value;
  final Function(String) onChanged;

  const TimePickerField({
    Key? key,
    required this.label,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(
          width: 60,
          child: TextField(
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: onChanged,
            controller: TextEditingController(
              text: value.toString(),
            )..selection = TextSelection.fromPosition(
                TextPosition(offset: value.toString().length),
              ),
          ),
        ),
      ],
    );
  }
}
