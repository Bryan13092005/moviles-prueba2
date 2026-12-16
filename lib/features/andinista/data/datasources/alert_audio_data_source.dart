import 'package:flutter/services.dart';

abstract interface class AlertAudioDataSource {
  Future<void> startAlarm();

  Future<void> stopAlarm();
}

class MethodChannelAlertAudioDataSource implements AlertAudioDataSource {
  const MethodChannelAlertAudioDataSource();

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
}
