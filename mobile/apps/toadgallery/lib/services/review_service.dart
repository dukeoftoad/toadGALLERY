import 'package:url_launcher/url_launcher_string.dart';

abstract final class ReviewService {
  static String get url => 'https://github.com/dukeoftoad/toadGALLERY';

  static Future<void> launch() {
    return launchUrlString(url, mode: LaunchMode.externalApplication);
  }
}
