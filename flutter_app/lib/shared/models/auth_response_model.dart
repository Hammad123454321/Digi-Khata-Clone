import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'business_model.dart';
import 'device_model.dart';
import 'user_model.dart';

/// Authentication Response Model
class AuthResponseModel extends Equatable {
  const AuthResponseModel({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.user,
    this.businesses,
    this.defaultBusinessId,
    this.device,
  });

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final UserModel user;
  final List<BusinessModel>? businesses;
  final String? defaultBusinessId;
  final DeviceModel? device;

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final payload = _unwrapPayload(json);
    final userJson = _asMap(payload['user'], fieldName: 'user');
    final deviceJson = _asOptionalMap(payload['device'], fieldName: 'device');

    return AuthResponseModel(
      accessToken: _requiredString(
        payload,
        const ['access_token', 'accessToken'],
      ),
      refreshToken:
          _optionalString(payload, const ['refresh_token', 'refreshToken']) ??
              '',
      tokenType:
          _optionalString(payload, const ['token_type', 'tokenType']) ??
              'bearer',
      user: UserModel.fromJson(userJson),
      businesses: _parseBusinesses(payload['businesses']),
      defaultBusinessId: _optionalString(
            payload,
            const ['default_business_id', 'defaultBusinessId'],
          ) ??
          _optionalString(
            userJson,
            const ['default_business_id', 'defaultBusinessId'],
          ),
      device: deviceJson != null ? DeviceModel.fromJson(deviceJson) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': tokenType,
      'user': user.toJson(),
      if (businesses != null)
        'businesses': businesses!.map((e) => e.toJson()).toList(),
      if (device != null) 'device': device!.toJson(),
    };
  }

  @override
  List<Object?> get props => [
        accessToken,
        refreshToken,
        tokenType,
        user,
        businesses,
        defaultBusinessId,
        device,
      ];

  static Map<String, dynamic> _unwrapPayload(Map<String, dynamic> raw) {
    var payload = raw;
    const wrapperKeys = ['data', 'payload', 'result'];
    for (final key in wrapperKeys) {
      if (_hasAuthFields(payload)) break;
      final candidate = payload[key];
      final nested = _asOptionalMap(candidate, fieldName: key);
      if (nested != null) {
        payload = nested;
      }
    }
    return payload;
  }

  static bool _hasAuthFields(Map<String, dynamic> map) {
    return map.containsKey('access_token') || map.containsKey('accessToken');
  }

  static String _requiredString(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value;
      }
    }
    throw const FormatException('Invalid auth payload: missing required field');
  }

  static String? _optionalString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value == null) continue;
      if (value is String) {
        final trimmed = value.trim();
        return trimmed.isEmpty ? null : trimmed;
      }
      return value.toString();
    }
    return null;
  }

  static List<BusinessModel>? _parseBusinesses(dynamic raw) {
    if (raw == null) return null;
    final decoded = _decodeMaybeJson(raw);
    if (decoded is! List) return null;
    final businesses = <BusinessModel>[];
    for (final item in decoded) {
      final map = _asOptionalMap(item, fieldName: 'business');
      if (map == null) continue;
      businesses.add(BusinessModel.fromJson(map));
    }
    return businesses;
  }

  static Map<String, dynamic> _asMap(
    dynamic raw, {
    required String fieldName,
  }) {
    final map = _asOptionalMap(raw, fieldName: fieldName);
    if (map == null) {
      throw FormatException('Invalid auth payload: "$fieldName" must be a map');
    }
    return map;
  }

  static Map<String, dynamic>? _asOptionalMap(
    dynamic raw, {
    required String fieldName,
  }) {
    if (raw == null) return null;
    final decoded = _decodeMaybeJson(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    if (decoded is String && decoded.trim().isEmpty) return null;
    throw FormatException('Invalid auth payload: "$fieldName" must be a map');
  }

  static dynamic _decodeMaybeJson(dynamic raw) {
    if (raw is! String) return raw;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return raw;

    final looksLikeJsonObject =
        trimmed.startsWith('{') && trimmed.endsWith('}');
    final looksLikeJsonArray = trimmed.startsWith('[') && trimmed.endsWith(']');
    final looksLikeQuotedJson =
        trimmed.startsWith('"') && trimmed.endsWith('"');

    if (!looksLikeJsonObject && !looksLikeJsonArray && !looksLikeQuotedJson) {
      return raw;
    }

    try {
      var decoded = jsonDecode(trimmed);
      if (decoded is String) {
        final secondPass = decoded.trim();
        if ((secondPass.startsWith('{') && secondPass.endsWith('}')) ||
            (secondPass.startsWith('[') && secondPass.endsWith(']'))) {
          decoded = jsonDecode(secondPass);
        }
      }
      return decoded;
    } catch (_) {
      return raw;
    }
  }
}
