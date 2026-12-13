import 'package:url_launcher/url_launcher.dart';

import 'location_service.dart';

Future<bool> openDirections(CampusPosition destination) async {
  final uri = Uri.parse('geo:0,0?q=${destination.latitude},${destination.longitude}');
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
