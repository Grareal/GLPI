import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiUsersRepository {
  GlpiUsersRepository._();

  static final GlpiUsersRepository instance = GlpiUsersRepository._();

  Future<List<GlpiUserRecord>> fetchUsers() async {
    final items = await GlpiApiService.instance.listItems(
      'User',
      start: 0,
      end: 400,
    );
    return items.map(GlpiUserRecord.fromMap).toList()
      ..sort(
        (a, b) => a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        ),
      );
  }

  Future<int> createUser({
    required String login,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
    required String comment,
    required String employeeNumber,
    int? userTitleId,
  }) {
    return GlpiApiService.instance.createItem('User', {
      'name': login.trim(),
      'firstname': firstName.trim(),
      'realname': lastName.trim(),
      'password': password,
      'password2': password,
      'email': email.trim(),
      'phone': phone.trim(),
      'comment': comment.trim(),
      'registration_number': employeeNumber.trim(),
      'usertitles_id': ?userTitleId,
      'is_active': 1,
    });
  }

  Future<void> updateUser({
    required int id,
    required String login,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String comment,
    required String employeeNumber,
    int? userTitleId,
  }) {
    return GlpiApiService.instance.updateItem('User', id, {
      'name': login.trim(),
      'firstname': firstName.trim(),
      'realname': lastName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'comment': comment.trim(),
      'registration_number': employeeNumber.trim(),
      'usertitles_id': ?userTitleId,
    });
  }

  Future<void> deleteUser(int id) {
    return GlpiApiService.instance.deleteItem('User', id);
  }
}
