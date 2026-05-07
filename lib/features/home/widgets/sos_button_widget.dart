import 'package:flutter/material.dart';

class SOSButtonWidget extends StatelessWidget {
  final AnimationController pulseController;
  final VoidCallback onSOSTrigger;

  const SOSButtonWidget({
    super.key,
    required this.pulseController,
    required this.onSOSTrigger,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseController,
      builder: (context, child) {
        return Container(
          width: 200 + (pulseController.value * 20),
          height: 200 + (pulseController.value * 20),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.2 + pulseController.value * 0.2),
                blurRadius: 30 + (pulseController.value * 20),
                spreadRadius: 5 + (pulseController.value * 10),
              ),
            ],
          ),
          child: child,
        );
      },
      child: GestureDetector(
        onLongPress: onSOSTrigger,
        onTap: onSOSTrigger,
        child: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.red.shade600,
                Colors.red.shade900,
              ],
            ),
            border: Border.all(
              color: Colors.red.shade400,
              width: 3,
            ),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.warning_rounded,
                size: 48,
                color: Colors.white,
              ),
              SizedBox(height: 8),
              Text(
                'SOS',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}