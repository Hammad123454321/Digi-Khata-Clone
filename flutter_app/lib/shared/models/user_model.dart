import 'package:equatable/equatable.dart';

/// User Model
class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.email,
    this.name,
    this.phone,
  });

  final String id;
  final String email;
  final String? name;
  final String? phone;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'].toString(),
      email: json['email'] as String,
      name: json['name'] as String?,
      phone: json['phone'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
    };
  }

  @override
  List<Object?> get props => [id, email, name, phone];
}
