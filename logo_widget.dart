import 'package:flutter/material.dart';

class LogoWidget extends StatelessWidget {
  final double size;
  final Color? color;

  const LogoWidget({super.key, this.size = 60, this.color});

  @override
  Widget build(BuildContext context) {
    final finalColor = color ?? Theme.of(context).colorScheme.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.medication_liquid_outlined,
          size: size,
          color: finalColor,
        ),
        const SizedBox(height: 8),
        Text(
          'MedRemind',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: size / 2.5,
            fontWeight: FontWeight.bold,
            color: finalColor,
          ),
        ),
      ],
    );
  }
}
