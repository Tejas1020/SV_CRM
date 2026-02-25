import 'package:http/http.dart' as http;
import 'dart:convert';

class EmailService {
  // Mailgun Configuration
  // Get your credentials from https://app.mailgun.com/app/sending/domains
  static const String _mailgunDomain =
      'YOUR_MAILGUN_DOMAIN'; // e.g., mg.yourdomain.com or sandbox123.mailgun.org
  static const String _mailgunApiKey =
      'YOUR_MAILGUN_API_KEY'; // Starts with 'key-...' or newer format
  static const String _fromEmail = 'LydianDigitalSolutions@svcm.com';
  static const String _fromName = 'CRM System';

  static Future<bool> sendEmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    try {
      print('📧 Sending email to $to via Mailgun...');

      // Mailgun API endpoint
      final url = Uri.parse(
        'https://api.mailgun.net/v3/$_mailgunDomain/messages',
      );

      // Create Basic Auth header
      final credentials = base64Encode(utf8.encode('api:$_mailgunApiKey'));

      // Send email via Mailgun API
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'from': '$_fromName <$_fromEmail>',
          'to': to,
          'subject': subject,
          'text': body,
          'html': '<p>${body.replaceAll('\n', '<br>')}</p>',
        },
      );

      print('Mailgun Response Status: ${response.statusCode}');
      print('Mailgun Response: ${response.body}');

      if (response.statusCode == 200) {
        print('✅ Email sent successfully via Mailgun');
        return true;
      } else {
        print('❌ Failed to send email via Mailgun: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Error sending email via Mailgun: $e');
      return false;
    }
  }
}
