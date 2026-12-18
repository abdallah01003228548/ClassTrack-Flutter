import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/app_primary_button.dart';
import 'package:flutter/material.dart';

/// Form card for joining a class by 6-character code or QR scan (FR2 + P6).
class JoinClassSection extends StatelessWidget {
  const JoinClassSection({
    super.key,
    required this.codeController,
    required this.isBusy,
    required this.errorMessage,
    required this.onJoinWithCode,
    required this.onScanQrCode,
  });

  final TextEditingController codeController;
  final bool isBusy;
  final String? errorMessage;
  final ValueChanged<String> onJoinWithCode;
  final VoidCallback onScanQrCode;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Join a class',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: codeController,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Enter join code',
            hintText: 'CT7K2P',
            prefixIcon: Icon(Icons.key_outlined),
          ),
          onSubmitted: onJoinWithCode,
        ),
        if (errorMessage != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(errorMessage!, style: const TextStyle(color: AppColors.error)),
        ],
        const SizedBox(height: 16),
        AppPrimaryButton(
          label: 'Join class',
          isLoading: isBusy,
          onPressed: () => onJoinWithCode(codeController.text),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: isBusy ? null : onScanQrCode,
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Scan QR code'),
        ),
      ],
    );
  }
}
