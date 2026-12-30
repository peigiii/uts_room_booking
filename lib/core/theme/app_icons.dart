import 'package:flutter/material.dart';

/// Shared Material outline icons. Filled variants identify selected navigation
/// destinations, map pins and small state indicators only.
abstract final class AppIcons {
  static const size = 22.0;
  static const actionSize = 20.0;
  static const home = Icons.home_outlined;
  static const homeSelected = Icons.home;
  static const rooms = Icons.meeting_room_outlined;
  static const roomsSelected = Icons.meeting_room;
  static const calendar = Icons.calendar_month_outlined;
  static const calendarSelected = Icons.calendar_month;
  static const profile = Icons.person_outline;
  static const profileSelected = Icons.person;
  static const assistant = Icons.auto_awesome_outlined;
  static const people = Icons.groups_outlined;
  static const clock = Icons.schedule_outlined;
  static const location = Icons.place_outlined;
  static const mapPin = Icons.location_on;
  static const directions = Icons.directions_outlined;
  static const visible = Icons.visibility_outlined;
  static const hidden = Icons.visibility_off_outlined;
  static const send = Icons.send_outlined;
  static const equipment = Icons.devices_outlined;
  static const projector = Icons.tv_outlined;
  static const microphone = Icons.mic_none_outlined;
  static const computer = Icons.computer_outlined;
  static const whiteboard = Icons.edit_note_outlined;
  static const checkCircle = Icons.check_circle_outline;
  static const add = Icons.add;
  static const remove = Icons.remove;
  static const close = Icons.close;
  static const arrowForward = Icons.arrow_forward;
  static const dropDown = Icons.arrow_drop_down;
  static const chevronLeft = Icons.chevron_left;
  static const chevronRight = Icons.chevron_right;
  static const expandLess = Icons.expand_less;
  static const expandMore = Icons.expand_more;
  static const check = Icons.check;
  static const doneAll = Icons.done_all;
  static const dot = Icons.circle;
  static const selected = Icons.radio_button_checked;
  static const blocked = Icons.block;
  static const brokenImage = Icons.broken_image_outlined;
  static const maintenance = Icons.build_circle_outlined;
  static const badge = Icons.badge_outlined;
  static const camera = Icons.camera_alt_outlined;
  static const copy = Icons.copy_outlined;
  static const document = Icons.description_outlined;
  static const email = Icons.email_outlined;
  static const eventAvailable = Icons.event_available_outlined;
  static const info = Icons.info_outline;
  static const keyboard = Icons.keyboard_outlined;
  static const lock = Icons.lock_outline;
  static const login = Icons.login;
  static const logout = Icons.logout;
  static const map = Icons.map_outlined;
  static const myLocation = Icons.my_location;
  static const nearMe = Icons.near_me_outlined;
  static const notificationsActive = Icons.notifications_active_outlined;
  static const notifications = Icons.notifications_none_rounded;
  static const photos = Icons.photo_library_outlined;
  static const qrCode = Icons.qr_code_2_outlined;
  static const refresh = Icons.refresh;
  static const warning = Icons.report_problem_outlined;
  static const search = Icons.search;
  static const history = Icons.timeline_outlined;
  static const filters = Icons.tune;
  static const upload = Icons.upload_file_outlined;
  static const wifi = Icons.wifi;
  static const offline = Icons.wifi_off_outlined;
  static const airConditioning = Icons.ac_unit;

  static IconData facility(String name) {
    final value = name.toLowerCase();
    if (value.contains('wi-fi') || value.contains('wifi') || value.contains('wireless')) return wifi;
    if (value.contains('project')) return projector;
    if (value.contains('air')) return airConditioning;
    if (value.contains('board')) return whiteboard;
    if (value.contains('computer')) return computer;
    if (value.contains('microphone')) return microphone;
    return equipment;
  }
}
