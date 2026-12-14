import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/campus_location.dart';
import '../models/route_result.dart';
import 'offline_campus.dart';

/// REST client for the Spring Boot campus navigation API with an offline
/// fallback.
///
/// Every call first tries the backend. When the server is unreachable, slow or
/// answers with an error, the same request is answered from the bundled campus
/// data so the app keeps working. [offlineMode] tells the UI which source is in
/// use.
class CampusApi {
  CampusApi({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? defaultBaseUrl,
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final OfflineCampus _offline = OfflineCampus.instance;

  /// True while answers come from the local campus data.
  final ValueNotifier<bool> offlineMode = ValueNotifier<bool>(false);

  // Short on purpose: a slow answer must fall back to the offline map fast.
  static const Duration _timeout = Duration(seconds: 10);

  /// Override at build time:
  /// `flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080`
  static String get defaultBaseUrl {
    const fromEnvironment = String.fromEnvironment('API_BASE_URL');
    if (fromEnvironment.isNotEmpty) {
      return fromEnvironment;
    }
    if (kIsWeb) {
      return 'http://127.0.0.1:8080';
    }
    // Android emulator reaches the host machine through 10.0.2.2.
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://127.0.0.1:8080';
  }

  Future<List<CampusLocation>> fetchLocations() async {
    final uri = Uri.parse('$baseUrl/api/v1/locations');
    try {
      final response = await _get(uri);
      final locations = response['locations'];
      if (locations is! List) {
        throw CampusApiException('The API did not return a location list.');
      }
      final parsed = locations
          .whereType<Map<String, dynamic>>()
          .map(CampusLocation.fromJson)
          .toList(growable: false);
      if (parsed.isEmpty) {
        throw CampusApiException('The API returned an empty campus map.');
      }
      _setOffline(false);
      return parsed;
    } on CampusApiException catch (error) {
      debugPrint('[CampusApi] locations fallback: $error');
      final local = await _offline.locations();
      if (local.isEmpty) {
        rethrow;
      }
      _setOffline(true);
      return local;
    }
  }

  Future<RouteResult> fetchRoute({
    required String sourceId,
    required String destinationId,
    required RouteAlgorithm algorithm,
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/route').replace(queryParameters: {
      'source': sourceId,
      'destination': destinationId,
      'algorithm': algorithm.wireName,
    });
    try {
      final json = await _get(uri);
      final result = RouteResult.fromJson(json);
      _setOffline(false);
      return result;
    } on TypeError {
      throw CampusApiException('Unexpected route response from the server.');
    } on CampusApiException catch (error) {
      debugPrint('[CampusApi] route fallback: $error');
      try {
        final local = await _offline.route(
          sourceId: sourceId,
          destinationId: destinationId,
          algorithm: algorithm,
        );
        _setOffline(true);
        return local;
      } on OfflineRouteException catch (offlineError) {
        throw CampusApiException(offlineError.message);
      }
    }
  }

  void _setOffline(bool value) {
    if (offlineMode.value != value) {
      offlineMode.value = value;
    }
  }

  Future<dynamic> _get(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(_timeout);
      final body = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as dynamic;
      if (response.statusCode >= 400) {
        final message = body is Map<String, dynamic>
            ? (body['message'] as String? ?? 'Request failed')
            : 'Request failed';
        throw CampusApiException(message);
      }
      return body;
    } on CampusApiException {
      rethrow;
    } on TimeoutException {
      throw CampusApiException(
          'The campus server did not answer in time. Is the backend running?');
    } catch (error) {
      debugPrint('[CampusApi] GET $uri failed: $error');
      throw CampusApiException(
          'Cannot reach the campus server at $baseUrl. Check the backend and your network.');
    }
  }

  void dispose() {
    offlineMode.dispose();
    _client.close();
  }
}

class CampusApiException implements Exception {
  CampusApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
