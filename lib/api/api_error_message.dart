import 'package:get/get.dart';

/// The message to show for a failed API call. Errors come back as
/// {"message": …, "errors": [{"code": …, "message": …}]}; the app used to show `statusText`
/// ("Bad Request", "Forbidden"), which hid the real reason: "Please try again after 45 seconds",
/// "Failed to send mail", "Credentials do not match".
extension ApiErrorMessage on Response {
  String get errorMessage {
    final dynamic data = body;
    if (data is Map) {
      final dynamic errors = data['errors'];
      if (errors is List && errors.isNotEmpty && errors.first is Map && (errors.first['message'] ?? '').toString().isNotEmpty) {
        return errors.first['message'].toString();
      }
      final dynamic message = data['message'];
      if (message is String && message.isNotEmpty && message != 'Successfully fetched') return message;
    }
    if (statusCode == 429) return 'too_many_attempts_try_later'.tr;
    if (statusCode == null || statusCode == 1 || statusCode == 500) return 'connection_problem_try_again'.tr;
    return statusText ?? 'something_went_wrong'.tr;
  }
}
