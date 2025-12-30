import 'package:flutter/material.dart';

class QuickActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const QuickActionButton(
      {super.key, required this.color, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10)),
          child: Column(
            children: [
              Icon(
                icon,
                color: color,
                size: 38,
              ),
            ],
          ),
        ),
        const SizedBox(
          height: 5,
        ),
        Text(
          text,
          style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
        ),
      ],
    );
  }
}
