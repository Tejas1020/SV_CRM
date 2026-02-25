import 'package:http/http.dart' as http;
// import 'dart:convert';

class SmsService {
  // Replace with your actual SMS provider's API URL
  static const String _baseUrl = 'https://www.fast2sms.com/dev/bulkV2';

  // Replace with your actual API Key
  static const String _apiKey = 'YOUR_API_KEY_HERE';

  /// Send SMS to a specific phone number
  static Future<bool> sendSms({
    required String phoneNumber,
    required String message,
  }) async {
    try {
      // Basic validation
      if (phoneNumber.isEmpty) {
        print('❌ Cannot send SMS: Phone number is empty');
        return false;
      }

      // Encode message for URL
      final encodedMessage = Uri.encodeComponent(message);

      // Construct URL (Example for Fast2SMS, adjust for your provider)
      // Most providers accept: ?authorization=KEY&message=MSG&language=english&route=q&numbers=NUM
      final _url = Uri.parse(
        '$_baseUrl?authorization=$_apiKey&message=$encodedMessage&language=english&route=q&numbers=$phoneNumber',
      );

      print('📨 Sending SMS to $phoneNumber: "$message"');

      // Check if API Key is configured
      if (_apiKey == 'YOUR_API_KEY_HERE') {
        print('⚠️ API Key not configured. Using Mock mode.');
        await Future.delayed(const Duration(milliseconds: 500));
        print('✅ (Mock) SMS sent successfully to $phoneNumber');
        return true;
      }

      final url = Uri.parse(
        '$_baseUrl?authorization=$_apiKey&message=$encodedMessage&language=english&route=q&numbers=$phoneNumber',
      );

      print('📨 Sending SMS to $phoneNumber...');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        print('✅ SMS sent successfully: ${response.body}');
        return true;
      } else {
        print(
          '❌ Failed to send SMS: ${response.statusCode} - ${response.body}',
        );
        return false;
      }
    } catch (e) {
      print('❌ Error sending SMS: $e');
      return false;
    }
  }
}
