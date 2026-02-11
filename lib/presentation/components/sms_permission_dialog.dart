import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SmsPermissionDialog extends StatelessWidget {
  final VoidCallback onGranted;
  final VoidCallback onDenied;

  const SmsPermissionDialog({
    super.key,
    required this.onGranted,
    required this.onDenied,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Row(
        children: [
          const Icon(
            Icons.message,
            color: Color(0xFF00A651),
            size: 28,
          ),
          const SizedBox(width: 12),
          Text(
            'Enable Auto-Savings',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Haba Haba needs to read your M-Pesa SMS messages to automatically save money when you spend.',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: const Color(0xFF525252),
            ),
          ),
          const SizedBox(height: 16),
          _buildBenefit('Automatic savings on every transaction'),
          _buildBenefit('AI-powered roundup recommendations'),
          _buildBenefit('No manual input needed'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock,
                  color: Color(0xFF00A651),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your messages are never stored or shared',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF166534),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onDenied,
          child: Text(
            'Not Now',
            style: GoogleFonts.inter(
              color: const Color(0xFF737373),
            ),
          ),
        ),
        ElevatedButton(
          onPressed: onGranted,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00A651),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            'Enable',
            style: GoogleFonts.inter(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildBenefit(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle,
            color: Color(0xFF00A651),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF404040),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
