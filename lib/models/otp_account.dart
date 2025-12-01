// lib/models/otp_account.dart

import 'package:otp/otp.dart' as otp_lib;

enum OtpType { totp, hotp }

class OtpAccount {
  final String id;
  final String secret;
  final String issuer;
  final String accountName;
  final int digits;
  final int period;
  final otp_lib.Algorithm algorithm;
  final OtpType type;
  final int counter;
  final int timeOffsetSeconds;

  OtpAccount({
    required this.id,
    required this.secret,
    required this.issuer,
    required this.accountName,
    this.digits = 6,
    this.period = 30,
    this.algorithm = otp_lib.Algorithm.SHA1,
    this.type = OtpType.totp,
    this.counter = 0,
    this.timeOffsetSeconds = 0,
  });

  // Creates a copy of this account with optionally modified fields
  OtpAccount copyWith({
    String? id,
    String? secret,
    String? issuer,
    String? accountName,
    int? digits,
    int? period,
    otp_lib.Algorithm? algorithm,
    OtpType? type,
    int? counter,
    int? timeOffsetSeconds,
  }) {
    return OtpAccount(
      id: id ?? this.id,
      secret: secret ?? this.secret,
      issuer: issuer ?? this.issuer,
      accountName: accountName ?? this.accountName,
      digits: digits ?? this.digits,
      period: period ?? this.period,
      algorithm: algorithm ?? this.algorithm,
      type: type ?? this.type,
      counter: counter ?? this.counter,
      timeOffsetSeconds: timeOffsetSeconds ?? this.timeOffsetSeconds,
    );
  }

  // Converts this account to a map for storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'secret': secret,
      'issuer': issuer,
      'accountName': accountName,
      'digits': digits,
      'period': period,
      'algorithm': _algorithmToString(algorithm),
      'type': type == OtpType.totp ? 'totp' : 'hotp',
      'counter': counter,
      'timeOffsetSeconds': timeOffsetSeconds,
    };
  }

  // Creates an account from a map (used for deserialization)
  factory OtpAccount.fromMap(Map<String, dynamic> map) {
    return OtpAccount(
      id: map['id'] as String,
      secret: map['secret'] as String,
      issuer: map['issuer'] as String,
      accountName: map['accountName'] as String,
      digits: map['digits'] as int? ?? 6,
      period: map['period'] as int? ?? 30,
      algorithm: _stringToAlgorithm(map['algorithm'] as String?),
      type: map['type'] == 'hotp' ? OtpType.hotp : OtpType.totp,
      counter: map['counter'] as int? ?? 0,
      timeOffsetSeconds: map['timeOffsetSeconds'] as int? ?? 0,
    );
  }

  // Converts Algorithm enum to string for storage
  static String _algorithmToString(otp_lib.Algorithm algorithm) {
    switch (algorithm) {
      case otp_lib.Algorithm.SHA1:
        return 'SHA1';
      case otp_lib.Algorithm.SHA256:
        return 'SHA256';
      case otp_lib.Algorithm.SHA512:
        return 'SHA512';
      default:
        return 'SHA1';
    }
  }

  // Converts string to Algorithm enum for deserialization
  static otp_lib.Algorithm _stringToAlgorithm(String? algorithmStr) {
    switch (algorithmStr?.toUpperCase()) {
      case 'SHA256':
        return otp_lib.Algorithm.SHA256;
      case 'SHA512':
        return otp_lib.Algorithm.SHA512;
      case 'SHA1':
      default:
        return otp_lib.Algorithm.SHA1;
    }
  }

  // JSON serialization convenience method
  Map<String, dynamic> toJson() => toMap();

  // JSON deserialization convenience method
  factory OtpAccount.fromJson(Map<String, dynamic> json) => OtpAccount.fromMap(json);

  @override
  String toString() {
    return 'OtpAccount(id: $id, issuer: $issuer, accountName: $accountName, type: $type)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OtpAccount && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}