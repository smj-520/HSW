import '../models/admin_models.dart';
import 'form_validators.dart';

const kEmailAlreadyRegistered = 'This email is already registered.';

String normalizeAccountEmail(String email) =>
    FormValidators.normalizeEmail(email);

bool emailsBelongToSameAccount(String a, String b) {
  final left = normalizeAccountEmail(a);
  final right = normalizeAccountEmail(b);
  return left.isNotEmpty && left == right;
}

Map<String, List<String>> duplicateEmailUids(Iterable<UserModel> users) {
  final byEmail = <String, List<String>>{};
  for (final user in users) {
    final key = normalizeAccountEmail(user.email);
    if (key.isEmpty) continue;
    byEmail.putIfAbsent(key, () => []).add(user.uid);
  }
  byEmail.removeWhere((_, uids) => uids.length < 2);
  return byEmail;
}
