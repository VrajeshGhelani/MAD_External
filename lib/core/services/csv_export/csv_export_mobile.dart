import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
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

  final Directory tempDir = await getTemporaryDirectory();
  final String filePath = '${tempDir.path}/$filename';
  final File csvFile = File(filePath);

  await csvFile.writeAsString(csvString);

  final XFile xFile = XFile(filePath);
  await Share.shareXFiles([xFile], text: 'Participant Attendance Export CSV');

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Attendance exported to temporary directory and ready to share!'),
      backgroundColor: const Color(0xFF10B981),
    ),
  );
}
