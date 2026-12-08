/// API-Specific Log Analysis Features
/// Enhanced analysis for API requests and responses
class APILogAnalyzer {
  // HTTP Status Code Categories
  static const Map<int, String> _statusCodes = {
    // 2xx Success
    200: '✅ OK',
    201: '✅ Created',
    204: '✅ No Content',
    // 3xx Redirect
    301: '🔄 Moved Permanently',
    302: '🔄 Found',
    304: '🔄 Not Modified',
    // 4xx Client Error
    400: '❌ Bad Request',
    401: '🔐 Unauthorized',
    403: '🚫 Forbidden',
    404: '❓ Not Found',
    429: '⏱️ Too Many Requests',
    // 5xx Server Error
    500: '💥 Internal Server Error',
    502: '💥 Bad Gateway',
    503: '💥 Service Unavailable',
  };


  // API Error Patterns
  static const Map<String, String> _apiErrorPatterns = {
    'timeout': '⏱️ REQUEST_TIMEOUT',
    'unauthorized': '🔐 AUTHENTICATION_FAILED',
    'forbidden': '🚫 ACCESS_DENIED',
    'not found': '❓ ENDPOINT_NOT_FOUND',
    'rate limit': '⛔ RATE_LIMITED',
    'invalid': '❌ INVALID_REQUEST',
    'malformed': '❌ MALFORMED_RESPONSE',
    'connection refused': '🔌 CONNECTION_REFUSED',
    'tls': '🔒 SSL_TLS_ERROR',
    'dns': '📡 DNS_RESOLUTION_ERROR',
  };

  /// Parse API request from log line
  static APIRequest? parseAPIRequest(String line) {
    // Pattern: GET /api/users HTTP/1.1
    final patterns = [
      RegExp(r'(GET|POST|PUT|DELETE|PATCH|HEAD|OPTIONS)\s+([^\s]+)\s+HTTP'),
      RegExp(r'(GET|POST|PUT|DELETE|PATCH|HEAD|OPTIONS)\s+"([^"]+)"'),
      RegExp(r'(GET|POST|PUT|DELETE|PATCH|HEAD|OPTIONS)\s+(\S+)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(line);
      if (match != null) {
        return APIRequest(
          method: match.group(1) ?? '',
          endpoint: match.group(2) ?? '',
          rawLine: line,
        );
      }
    }
    return null;
  }

  /// Parse HTTP Status Code
  static APIResponse? parseAPIResponse(String line) {
    // Pattern: HTTP/1.1 200 OK or "status": 200 or status=200
    final patterns = [
      RegExp(r'HTTP/[\d.]+\s+(\d{3})'),
      RegExp(r'"status"\s*:\s*(\d{3})'),
      RegExp(r'status\s*=\s*(\d{3})'),
      RegExp(r'\[(\d{3})\]'),
      RegExp(r'Status:\s*(\d{3})'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(line);
      if (match != null) {
        final statusCode = int.tryParse(match.group(1) ?? '');
        if (statusCode != null) {
          return APIResponse(
            statusCode: statusCode,
            statusText: _statusCodes[statusCode] ?? '❓ Unknown',
            rawLine: line,
          );
        }
      }
    }
    return null;
  }

  /// Extract response time from log line
  static int? parseResponseTime(String line) {
    // Pattern: duration=1234ms or response_time: 1234 or time: 1.234s
    final patterns = [
      RegExp(r'duration\s*[:=]\s*(\d+)\s*ms'),
      RegExp(r'response_time\s*[:=]\s*(\d+)'),
      RegExp(r'time\s*[:=]\s*([\d.]+)\s*s'),
      RegExp(r'took\s+(\d+)\s*ms'),
      RegExp(r'elapsed\s*[:=]\s*(\d+)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(line);
      if (match != null) {
        final timeStr = match.group(1) ?? '0';
        if (timeStr.contains('.')) {
          // Convert seconds to milliseconds
          return (double.parse(timeStr) * 1000).toInt();
        } else {
          return int.tryParse(timeStr) ?? 0;
        }
      }
    }
    return null;
  }

  /// Analyze complete API logs
  static APILogAnalysisResult analyzeAPILogs(String content) {
    final lines = content.split('\n');
    final requests = <APIRequest>[];
    final responses = <APIResponse>[];
    final statusCounts = <int, int>{};
    final methodCounts = <String, int>{};
    final endpointCounts = <String, int>{};
    final responseTimes = <int>[];
    final errors = <String>[];
    final slowRequests = <String>[];

    int totalRequests = 0;
    int successCount = 0;
    int clientErrorCount = 0;
    int serverErrorCount = 0;
    int averageResponseTime = 0;

    for (final line in lines) {
      if (line.trim().isEmpty) continue;

      // Parse request
      final request = parseAPIRequest(line);
      if (request != null) {
        requests.add(request);
        totalRequests++;
        methodCounts[request.method] = (methodCounts[request.method] ?? 0) + 1;
        endpointCounts[request.endpoint] = (endpointCounts[request.endpoint] ?? 0) + 1;
      }

      // Parse response
      final response = parseAPIResponse(line);
      if (response != null) {
        responses.add(response);
        statusCounts[response.statusCode] = (statusCounts[response.statusCode] ?? 0) + 1;

        // Count by category
        if (response.statusCode >= 200 && response.statusCode < 300) {
          successCount++;
        } else if (response.statusCode >= 400 && response.statusCode < 500) {
          clientErrorCount++;
          errors.add(line);
        } else if (response.statusCode >= 500) {
          serverErrorCount++;
          errors.add(line);
        }
      }

      // Parse response time
      final time = parseResponseTime(line);
      if (time != null && time > 0) {
        responseTimes.add(time);
        if (time > 5000) {
          // Flag slow requests (>5s)
          slowRequests.add(line);
        }
      }

      // Detect API errors
      for (final entry in _apiErrorPatterns.entries) {
        if (line.toLowerCase().contains(entry.key)) {
          errors.add('${entry.value}: $line');
        }
      }
    }

    if (responseTimes.isNotEmpty) {
      averageResponseTime = responseTimes.reduce((a, b) => a + b) ~/ responseTimes.length;
    }

    return APILogAnalysisResult(
      totalRequests: totalRequests,
      totalResponses: responses.length,
      successCount: successCount,
      clientErrorCount: clientErrorCount,
      serverErrorCount: serverErrorCount,
      statusCounts: statusCounts,
      methodCounts: methodCounts,
      endpointCounts: endpointCounts,
      averageResponseTime: averageResponseTime,
      fastestResponse: responseTimes.isNotEmpty ? responseTimes.reduce((a, b) => a < b ? a : b) : 0,
      slowestResponse: responseTimes.isNotEmpty ? responseTimes.reduce((a, b) => a > b ? a : b) : 0,
      slowRequests: slowRequests,
      errors: errors.take(20).toList(),
      requests: requests.take(50).toList(),
      responses: responses.take(50).toList(),
      summary: _generateAPISummary(
        totalRequests,
        successCount,
        clientErrorCount,
        serverErrorCount,
        averageResponseTime,
        statusCounts,
        methodCounts,
      ),
    );
  }

  /// Generate API Analysis Summary
  static String _generateAPISummary(
    int total,
    int success,
    int clientError,
    int serverError,
    int avgTime,
    Map<int, int> statusCounts,
    Map<String, int> methodCounts,
  ) {
    final buffer = StringBuffer();
    buffer.writeln('📊 API LOG ANALYSIS SUMMARY');
    buffer.writeln('─' * 50);
    buffer.writeln('Total Requests:    $total');
    buffer.writeln('✅ Success (2xx):   $success (${((success / total) * 100).toStringAsFixed(1)}%)');
    buffer.writeln('❌ Client Error:    $clientError (${((clientError / total) * 100).toStringAsFixed(1)}%)');
    buffer.writeln('💥 Server Error:    $serverError (${((serverError / total) * 100).toStringAsFixed(1)}%)');
    buffer.writeln('');
    buffer.writeln('⏱️  Average Response Time: ${avgTime}ms');

    if (methodCounts.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('HTTP Methods Used:');
      for (final entry in methodCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))) {
        buffer.writeln('  ${entry.key}: ${entry.value}x');
      }
    }

    if (statusCounts.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('Status Codes:');
      for (final entry in (statusCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
          .take(10)) {
        buffer.writeln('  ${entry.key} ${_statusCodes[entry.key] ?? 'Unknown'}: ${entry.value}x');
      }
    }

    // Risk assessment
    if (serverError > 5) {
      buffer.writeln('');
      buffer.writeln('⚠️  RISK LEVEL: HIGH - Multiple server errors detected');
    } else if (clientError > 20 || serverError > 0) {
      buffer.writeln('');
      buffer.writeln('⚠️  RISK LEVEL: MEDIUM - Check error patterns');
    } else {
      buffer.writeln('');
      buffer.writeln('✅ RISK LEVEL: GOOD - API functioning normally');
    }

    return buffer.toString();
  }

  /// Detect authentication issues
  static List<String> detectAuthIssues(String content) {
    final issues = <String>[];
    final lines = content.split('\n');

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('401') || lower.contains('unauthorized')) {
        issues.add('🔐 Authentication Failure: $line');
      }
      if (lower.contains('403') || lower.contains('forbidden')) {
        issues.add('🚫 Authorization Failure: $line');
      }
      if (lower.contains('invalid token') || lower.contains('expired token')) {
        issues.add('🔑 Token Issue: $line');
      }
    }

    return issues;
  }

  /// Detect rate limiting
  static List<String> detectRateLimiting(String content) {
    final issues = <String>[];
    final lines = content.split('\n');

    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('429') || lower.contains('rate limit') || lower.contains('too many')) {
        issues.add('⛔ Rate Limited: $line');
      }
      if (lower.contains('x-ratelimit') || lower.contains('x-rate-limit')) {
        issues.add('⚠️  Rate Limit Header: $line');
      }
    }

    return issues;
  }

  /// Find slow API endpoints
  static Map<String, int> findSlowEndpoints(String content) {
    final slowEndpoints = <String, int>{};
    final lines = content.split('\n');

    for (final line in lines) {
      final request = parseAPIRequest(line);
      final time = parseResponseTime(line);

      if (request != null && time != null && time > 1000) {
        final key = '${request.method} ${request.endpoint}';
        slowEndpoints[key] = (slowEndpoints[key] ?? 0) + 1;
      }
    }

    return slowEndpoints;
  }

  /// Export API analysis as report
  static String exportAPIAnalysis(APILogAnalysisResult result) {
    final buffer = StringBuffer();
    buffer.writeln('═' * 60);
    buffer.writeln('API LOG ANALYSIS REPORT');
    buffer.writeln('═' * 60);
    buffer.writeln();
    buffer.writeln(result.summary);
    buffer.writeln();
    buffer.writeln('═' * 60);

    if (result.errors.isNotEmpty) {
      buffer.writeln('\n🔴 ERRORS DETECTED:');
      buffer.writeln('─' * 60);
      for (int i = 0; i < result.errors.length && i < 10; i++) {
        buffer.writeln('${i + 1}. ${result.errors[i]}');
      }
    }

    if (result.slowRequests.isNotEmpty) {
      buffer.writeln('\n⏱️  SLOW REQUESTS (>5s):');
      buffer.writeln('─' * 60);
      for (int i = 0; i < result.slowRequests.length && i < 5; i++) {
        buffer.writeln('${i + 1}. ${result.slowRequests[i]}');
      }
    }

    buffer.writeln('\n═' * 60);
    return buffer.toString();
  }
}

/// Model for API Request
class APIRequest {
  final String method;
  final String endpoint;
  final String rawLine;

  APIRequest({
    required this.method,
    required this.endpoint,
    required this.rawLine,
  });

  Map<String, dynamic> toJson() => {
    'method': method,
    'endpoint': endpoint,
    'rawLine': rawLine,
  };
}

/// Model for API Response
class APIResponse {
  final int statusCode;
  final String statusText;
  final String rawLine;

  APIResponse({
    required this.statusCode,
    required this.statusText,
    required this.rawLine,
  });

  Map<String, dynamic> toJson() => {
    'statusCode': statusCode,
    'statusText': statusText,
    'rawLine': rawLine,
  };
}

/// Model for API Log Analysis Results
class APILogAnalysisResult {
  final int totalRequests;
  final int totalResponses;
  final int successCount;
  final int clientErrorCount;
  final int serverErrorCount;
  final Map<int, int> statusCounts;
  final Map<String, int> methodCounts;
  final Map<String, int> endpointCounts;
  final int averageResponseTime;
  final int fastestResponse;
  final int slowestResponse;
  final List<String> slowRequests;
  final List<String> errors;
  final List<APIRequest> requests;
  final List<APIResponse> responses;
  final String summary;

  APILogAnalysisResult({
    required this.totalRequests,
    required this.totalResponses,
    required this.successCount,
    required this.clientErrorCount,
    required this.serverErrorCount,
    required this.statusCounts,
    required this.methodCounts,
    required this.endpointCounts,
    required this.averageResponseTime,
    required this.fastestResponse,
    required this.slowestResponse,
    required this.slowRequests,
    required this.errors,
    required this.requests,
    required this.responses,
    required this.summary,
  });

  Map<String, dynamic> toJson() => {
    'totalRequests': totalRequests,
    'totalResponses': totalResponses,
    'successCount': successCount,
    'clientErrorCount': clientErrorCount,
    'serverErrorCount': serverErrorCount,
    'statusCounts': statusCounts,
    'methodCounts': methodCounts,
    'endpointCounts': endpointCounts,
    'averageResponseTime': averageResponseTime,
    'fastestResponse': fastestResponse,
    'slowestResponse': slowestResponse,
    'slowRequests': slowRequests,
    'errors': errors,
    'summary': summary,
  };
}
