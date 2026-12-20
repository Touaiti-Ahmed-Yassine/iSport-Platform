import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Push notification permission states (US-34).
enum PushPermissionStatus {
  granted,
  denied,
  provisional,
  unavailable,
}

/// Incoming push payload normalized for foreground/background/tap handling.
class PushNotificationPayload {
  final int? eventId;
  final String title;
  final String body;
  final Map<String, dynamic> rawData;

  const PushNotificationPayload({
    this.eventId,
    required this.title,
    required this.body,
    this.rawData = const {},
  });

  factory PushNotificationPayload.fromData(Map<String, dynamic> data) {
    final rawEventId = data['eventId'];
    final parsedEventId = rawEventId is num
        ? rawEventId.toInt()
        : int.tryParse(rawEventId?.toString() ?? '');
    return PushNotificationPayload(
      eventId: parsedEventId,
      title: (data['title'] as String?) ?? 'iSport',
      body: (data['body'] as String?) ?? 'Nouveau message',
      rawData: data,
    );
  }
}

/// Clean provider abstraction so Firebase Cloud Messaging (FCM) can be plugged in
/// without changing UI or API logic.
///
/// ASSUMPTION - confirm with Ahmed Yassine: FCM is the planned provider.
/// Real `firebase_core` / `firebase_messaging` dependencies are intentionally NOT
/// added until the team approves the provider and provisions credentials.
abstract class PushNotificationProvider {
  Future<PushPermissionStatus> requestPermission();
  Future<String?> getDeviceToken();
  Stream<String> onTokenRefresh();
  Stream<PushNotificationPayload> onForegroundMessage();
  Stream<PushNotificationPayload> onNotificationTap();
}

/// Safe placeholder provider used before real FCM credentials are configured.
class PlaceholderPushProvider implements PushNotificationProvider {
  @override
  Future<PushPermissionStatus> requestPermission() async {
    return PushPermissionStatus.unavailable;
  }

  @override
  Future<String?> getDeviceToken() async {
    // Configure FCM via dart-define/config files once approved by the team.
    return null;
  }

  @override
  Stream<String> onTokenRefresh() => const Stream<String>.empty();

  @override
  Stream<PushNotificationPayload> onForegroundMessage() =>
      const Stream<PushNotificationPayload>.empty();

  @override
  Stream<PushNotificationPayload> onNotificationTap() =>
      const Stream<PushNotificationPayload>.empty();
}

/// Coordinates permission requests, backend device token registration,
/// foreground/background handling, tap navigation, and reconnection retries (US-34).
class PushNotificationCoordinator {
  final PushNotificationProvider provider;
  final String baseUrl;
  final String? Function() getAuthToken;
  final void Function(PushNotificationPayload payload)? onForeground;
  final void Function(int eventId)? onOpenEvent;
  final http.Client _client;

  String? _lastRegisteredToken;
  String? _pendingToken;

  PushNotificationCoordinator({
    required this.provider,
    required this.baseUrl,
    required this.getAuthToken,
    this.onForeground,
    this.onOpenEvent,
    http.Client? client,
  }) : _client = client ?? http.Client();

  String get _platformName {
    if (kIsWeb) return 'WEB';
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'IOS';
      default:
        return 'ANDROID';
    }
  }

  /// Requests permission, registers the token if granted, and listens for events.
  Future<PushPermissionStatus> initialize() async {
    final status = await provider.requestPermission();
    if (status == PushPermissionStatus.denied ||
        status == PushPermissionStatus.unavailable) {
      // Graceful fallback: do not block app usage when notifications are denied.
      return status;
    }

    final token = await provider.getDeviceToken();
    if (token != null && token.isNotEmpty) {
      await _registerTokenSafely(token);
    }

    provider.onTokenRefresh().listen(_registerTokenSafely);
    provider.onForegroundMessage().listen((payload) {
      onForeground?.call(payload);
    });
    provider.onNotificationTap().listen((payload) {
      if (payload.eventId != null) {
        onOpenEvent?.call(payload.eventId!);
      }
    });

    return status;
  }

  /// Retries registering a pending token after reconnection or login.
  Future<void> retryPendingRegistration() async {
    if (_pendingToken != null && _pendingToken!.isNotEmpty) {
      await _registerTokenSafely(_pendingToken!);
    }
  }

  /// Deactivates the current device token on logout.
  Future<void> unregisterOnLogout() async {
    final token = _lastRegisteredToken;
    final authToken = getAuthToken();
    if (token == null || authToken == null || authToken.isEmpty) {
      return;
    }
    try {
      await _client
          .delete(
            Uri.parse('$baseUrl/notifications/device-tokens/${Uri.encodeComponent(token)}'),
            headers: {'Authorization': 'Bearer $authToken'},
          )
          .timeout(const Duration(seconds: 10));
      _lastRegisteredToken = null;
    } catch (_) {
      // Token will be refreshed/reassigned on next login.
    }
  }

  Future<void> _registerTokenSafely(String token) async {
    final authToken = getAuthToken();
    if (authToken == null || authToken.isEmpty) {
      _pendingToken = token;
      return;
    }
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/notifications/device-tokens'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({
              'token': token,
              'platform': _platformName,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        _lastRegisteredToken = token;
        _pendingToken = null;
      } else {
        _pendingToken = token;
      }
    } catch (_) {
      _pendingToken = token;
    }
  }
}
