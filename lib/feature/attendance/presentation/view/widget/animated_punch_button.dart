import 'dart:math' as math;

import 'package:classtrack/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Animated PUNCH IN button combining an implicit color transition with an
/// explicit horizontal shake animation on rejection (P5).
class AnimatedPunchButton extends StatelessWidget {
  const AnimatedPunchButton({
    super.key,
    required this.shakeAnimation,
    required this.accepted,
    required this.isBusy,
    required this.isDisabled,
    required this.onTap,
  });

  final Animation<double> shakeAnimation;
  final bool? accepted;
  final bool isBusy;
  final bool isDisabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    final buttonColor = accepted == false ? AppColors.error : AppColors.success;
    final buttonLabel = accepted == true
        ? 'ACCEPTED'
        : accepted == false
            ? 'REJECTED'
            : 'PUNCH IN';
    final buttonIcon = accepted == true
        ? Icons.check_circle_outline
        : accepted == false
            ? Icons.cancel_outlined
            : Icons.location_on_outlined;

    return AnimatedBuilder(
      animation: shakeAnimation,
      builder: (BuildContext context, Widget? child) {
        final progress = shakeAnimation.value;
        final offset = math.sin(progress * math.pi * 4) * 8 * (1 - progress);
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: AnimatedContainer(
        key: const Key('punchButton'),
        duration:
            animationsDisabled ? Duration.zero : const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        height: 72,
        decoration: BoxDecoration(
          color: buttonColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isDisabled ? null : onTap,
            child: Center(
              child: isBusy
                  ? const SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(buttonIcon, color: Colors.white, size: 26),
                        const SizedBox(width: 10),
                        Text(
                          buttonLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
