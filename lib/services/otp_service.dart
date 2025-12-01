import 'package:otp/otp.dart';

class OtpService {
  const OtpService();

  String generateTotpCode({
    required String secret,
    required int digits,
    required int period,
    required Algorithm algorithm,
    required int timeOffsetSeconds, // Add new parameter
  }) {
    // Apply the offset to the current time
    final int timeInMillis = DateTime.now().millisecondsSinceEpoch + (timeOffsetSeconds * 1000);

    return OTP.generateTOTPCodeString(
      secret,
      timeInMillis, // Use the adjusted time
      length: digits,
      interval: period,
      algorithm: algorithm,
      isGoogle: true,
    );
  }

  int getRemainingSeconds({required int period}) {
    // Note: The countdown display will not reflect the offset, which is the
    // standard behavior as it shows the true time window, not the adjusted one.
    final now = DateTime.now().millisecondsSinceEpoch / 1000;
    return period - (now % period).floor();
  }
}