class UserModel {
  const UserModel({
    required this.id,
    required this.login,
    required this.email,
  });

  final int id;
  final String login;
  final String email;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num).toInt(),
      login: (json['login'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
    );
  }
}

class AuthResponseModel {
  const AuthResponseModel({
    required this.id,
    required this.login,
    required this.email,
    required this.token,
    required this.tokenType,
  });

  final int id;
  final String login;
  final String email;
  final String token;
  final String tokenType;

  UserModel toUser() => UserModel(id: id, login: login, email: email);

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final token = json['token'] as String?;
    if (token == null || token.isEmpty) {
      throw const FormatException('Token JWT manquant dans la réponse.');
    }

    return AuthResponseModel(
      id: (json['id'] as num).toInt(),
      login: (json['login'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      token: token,
      tokenType: (json['tokenType'] as String?) ?? 'Bearer',
    );
  }
}