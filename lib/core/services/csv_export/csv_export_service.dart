import 'csv_export_stub.dart'
    if (dart.library.html) 'csv_export_web.dart'
    if (dart.library.io) 'csv_export_mobile.dart';
import '../../../features/checkin/models/participant_model.dart';
import 'package:flutter/material.dart';

class CsvExportService {
  /// Exports the list of participants as a CSV file cross-platform.
  /// On Web, it triggers an in-memory browser download.
  /// On Mobile, it saves the file locally and prompts a native Share dialogue.
  static Future<void> export(
    BuildContext context,
    List<ParticipantModel> participants, {
    String filename = 'attendance_export.csv',
  }) async {
    try {
      if (participants.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No participants available to export.'),
            backgroundColor: Color(0xFFF59E0B),
          ),
        );
        return;
      }
      
      await exportParticipantsToCsv(context, participants, filename);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to export CSV: $e'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }
}
