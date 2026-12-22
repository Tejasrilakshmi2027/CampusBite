import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/data/auth_repository.dart';
import '../features/intentions/data/intention_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final intentionRepositoryProvider = Provider<IntentionRepository>((ref) {
  return IntentionRepository();
});