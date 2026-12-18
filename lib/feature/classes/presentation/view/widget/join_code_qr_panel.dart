import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Displays a class join code, its QR code, and a copy action (FR2 + P6).
class JoinCodeQrPanel extends StatelessWidget {
  const JoinCodeQrPanel({super.key, required this.joinCode});

  final String joinCode;

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: joinCode));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Join code $joinCode copied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Text(
          'Students join with this code',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        Text(
          joinCode,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            letterSpacing: 5,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox.square(
          dimension: 180,
          child: QrImageView(
            data: joinCode,
            size: 180,
            backgroundColor: AppColors.surface,
            semanticsLabel: 'QR code for join code $joinCode',
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: () => _copyCode(context),
              icon: const Icon(Icons.copy_outlined, size: 18),
              label: const Text('Copy code'),
            ),
            const Chip(
              avatar: Icon(Icons.qr_code_scanner, size: 18),
              label: Text('QR join available'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Opens a modal dialog showing [classRoom]'s join code and QR code.
Future<void> showJoinCodeQrDialog(BuildContext context, ClassRoom classRoom) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(classRoom.name),
      content: SingleChildScrollView(
        child: JoinCodeQrPanel(joinCode: classRoom.joinCode),
      ),
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
