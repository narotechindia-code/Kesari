import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/firebase_service.dart';

final firebaseServiceProvider = Provider<FirebaseService>((ref) {
  return FirebaseService();
});

final authInitProvider = FutureProvider<void>((ref) async {
  final firebaseService = ref.read(firebaseServiceProvider);
  await firebaseService.initialize();
});
