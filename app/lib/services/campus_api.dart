import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/campus_location.dart';
import '../models/route_result.dart';

/// Thin REST client for the Spring Boot campus navigation API.
class CampusApi {
  CampusApi({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? defaultBaseUrl,
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  // Generous: emulators take several seconds to answer under load.
  static const Duration _timeout = Duration(seconds: 25);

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
    final response = await _get(uri);
    final locations = response['locations'];
    if (locations is! List) {
      throw CampusApiException('The API did not return a location list.');
    }
    return locations
        .whereType<Map<String, dynamic>>()
        .map(CampusLocation.fromJson)
        .toList(growable: false);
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
    final json = await _get(uri);
    try {
      return RouteResult.fromJson(json);
    } on TypeError {
      throw CampusApiException('Unexpected route response from the server.');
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

  void dispose() => _client.close();
}

class CampusApiException implements Exception {
  CampusApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
