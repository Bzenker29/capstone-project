//import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<void> requestExactAlarmPermission() async {
    final permission = Permission.scheduleExactAlarm;
    print('permission ' + (await permission.isGranted).toString());
    if (await permission.isDenied) {
      await permission.request();
    }
  }

  static Future<void> openSettings() async {
    print('permission ' +
        (await Permission.scheduleExactAlarm.isGranted).toString());
    openAppSettings();
  }

  static Future<void> denyExactAlarmPermission() async {
    if (await Permission.scheduleExactAlarm.isGranted) {
      await Permission.scheduleExactAlarm.request();
    }
  }
}
