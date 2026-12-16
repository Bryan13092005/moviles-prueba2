import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

abstract interface class AlertAudioDataSource {
  Future<void> startAlarm();

  Future<void> stopAlarm();

  Future<void> startAndinistaSession();

  Future<void> stopAndinistaSession();
}

class MethodChannelAlertAudioDataSource implements AlertAudioDataSource {
  const MethodChannelAlertAudioDataSource({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });

  final String supabaseUrl;
  final String supabaseAnonKey;

  static const MethodChannel _channel = MethodChannel(
    'com.rescate.montana/alert_audio',
  );

  @override
  Future<void> startAlarm() async {
    await _channel.invokeMethod<void>('startAlert');
  }

  @override
  Future<void> stopAlarm() async {
    await _channel.invokeMethod<void>('stopAlert');
  }

  @override
  Future<void> startAndinistaSession() async {
    final notificationStatus = await Permission.notification.status;
    if (!notificationStatus.isGranted) {
      await Permission.notification.request();
    }
    await _channel.invokeMethod<void>('startAndinistaSession', {
      'supabaseUrl': supabaseUrl,
      'supabaseAnonKey': supabaseAnonKey,
    });
  }

  @override
  Future<void> stopAndinistaSession() async {
    await _channel.invokeMethod<void>('stopAndinistaSession');
  }
}
