// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import '../../../features/checkin/models/participant_model.dart';
import 'package:flutter/material.dart';
import 'package:csv/csv.dart';

Future<void> exportParticipantsToCsv(
  BuildContext context,
  List<ParticipantModel> participants,
  String filename,
) async {
  final List<List<dynamic>> csvData = [
    ['ID', 'Name', 'Email', 'Ticket Type', 'Status', 'Check-In Time']
  ];

  for (var p in participants) {
    csvData.add([
      p.id,
      p.name,
      p.email,
      p.ticketType,
      p.isCheckedIn ? 'Checked-In' : 'Pending',
      p.checkInTimestamp != null ? p.checkInTimestamp!.toIso8601String() : 'N/A'
    ]);
  }

  final String csvString = const ListToCsvConverter().convert(csvData);

  // Web Blob implementation for safe cross-origin downloads and special characters
  final blob = html.Blob([csvString], 'text/csv;charset=utf-8');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final html.AnchorElement anchor = html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..style.display = 'none';

  html.document.body?.children.add(anchor);
  anchor.click();
  html.document.body?.children.remove(anchor);
  html.Url.revokeObjectUrl(url);

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('$filename downloaded successfully!'),
      backgroundColor: const Color(0xFF10B981),
    ),
  );
}
