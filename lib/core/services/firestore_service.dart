import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/checkin/models/checkin_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Uploads a check-in record to the Cloud Firestore 'checkins' collection.
  /// Prevents duplicates by using the participant's unique check-in ID as the doc ID.
  Future<void> uploadCheckIn(CheckInModel checkIn) async {
    try {
      await _firestore.collection('checkins').doc(checkIn.id).set(checkIn.toMap());
    } on FirebaseException catch (e) {
      throw Exception('Firestore upload failed: ${e.message}');
    } catch (e) {
      throw Exception('Unknown upload error occurred: $e');
    }
  }
}
