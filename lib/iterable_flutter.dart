import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

typedef OpenedNotificationHandler = void Function(Map openedResult);

/// Returns a fresh JWT for the signed-in user, or null when none is available.
typedef AuthTokenRequestedHandler = Future<String?> Function();

// ignore: avoid_classes_with_only_static_members
class IterableFlutter {
  static const MethodChannel _channel = MethodChannel('iterable_flutter');

  static OpenedNotificationHandler? _onOpenedNotification;
  static AuthTokenRequestedHandler? _onAuthTokenRequested;

  /// Pass [onAuthTokenRequested] only with a JWT-enabled API key: the native
  /// SDK then calls it whenever Iterable needs a new token for the user.
  static Future<void> initialize({
    required String apiKey,
    required String pushIntegrationName,
    bool activeLogDebug = false,
    AuthTokenRequestedHandler? onAuthTokenRequested,
  }) async {
    _onAuthTokenRequested = onAuthTokenRequested;
    await _channel.invokeMethod(
      'initialize',
      {
        'apiKey': apiKey,
        'pushIntegrationName': pushIntegrationName,
        'activeLogDebug': activeLogDebug,
        'authEnabled': onAuthTokenRequested != null,
      },
    );
    _channel.setMethodCallHandler(nativeMethodCallHandler);
  }

  /// [jwt] is required when the API key is JWT-enabled.
  static Future<void> setEmail(String email, {String? jwt}) async {
    // A bare string keeps the channel payload unchanged for callers without a JWT.
    await _channel.invokeMethod(
      'setEmail',
      jwt == null ? email : {'email': email, 'jwt': jwt},
    );
  }

  static Future<void> setUserId(String userId) async {
    await _channel.invokeMethod('setUserId', userId);
  }

  static Future<void> track(
    String event, {
    Map<String, dynamic>? dataFields,
  }) async {
    await _channel
        .invokeMethod('track', {"event": event, "dataFields": dataFields});
  }

  static Future<void> registerForPush() async {
    await _channel.invokeMethod('registerForPush');
  }

  static Future<void> signOut() async {
    await _channel.invokeMethod('signOut');
  }

  static Future<void> checkRecentNotification() async {
    await _channel.invokeMethod('checkRecentNotification');
  }

  static Future<void> updateUser({required Map<String, dynamic> params}) async {
    await _channel.invokeMethod(
      'updateUser',
      {
        'params': params,
      },
    );
  }

  // ignore: use_setters_to_change_properties
  static void setNotificationOpenedHandler(OpenedNotificationHandler handler) {
    _onOpenedNotification = handler;
  }

  static Future<dynamic> nativeMethodCallHandler(MethodCall methodCall) async {
    if (methodCall.method == 'onAuthTokenRequested') {
      return _requestAuthToken();
    }

    final arguments = methodCall.arguments as Map<dynamic, dynamic>;
    final argumentsCleaned = sanitizeArguments(arguments);

    switch (methodCall.method) {
      case "openedNotificationHandler":
        _onOpenedNotification?.call(argumentsCleaned);
        return "This data from native.....";
      default:
        return "Nothing";
    }
  }

  static Future<String?> _requestAuthToken() async {
    try {
      return await _onAuthTokenRequested?.call();
    } catch (_) {
      // Null tells the native SDK to apply its retry policy.
      return null;
    }
  }

  static Map<String, dynamic> sanitizeArguments(
      Map<dynamic, dynamic> arguments) {
    final result = arguments;

    final data = result['additionalData'];
    data.forEach((key, value) {
      if (value is String) {
        if (value[0] == '{' && value[value.length - 1] == '}') {
          data[key] = _stringJsonToMap(value);
        }
      }
    });
    result['additionalData'] = data;

    return Map<String, dynamic>.from(result);
  }

  static Map<dynamic, dynamic> _stringJsonToMap(String stringJson) {
    final stringClean = stringJson.replaceAll('&quot;', '"');

    return jsonDecode(stringClean) as Map<dynamic, dynamic>;
  }
}
