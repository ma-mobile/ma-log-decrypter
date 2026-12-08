/// AI-Powered Log Analysis Service
/// Provides intelligent analysis of log files without external API calls
/// Features: Error detection, pattern recognition, anomaly detection, API log analysis
class AILogAnalyzer {
  // Detect if log contains API requests/responses
  static bool isAPILog(String content) {
    final lowerContent = content.toLowerCase();
    final apiIndicators = [
      'http/',
      'get ',
      'post ',
      'put ',
      'delete ',
      'patch ',
      'status',
      'response',
      'request',
      '/api/',
      'endpoint',
      'json',
      'unauthorized',
      '401',
      '200',
      '404',
      '500',
    ];
    
    int matches = 0;
    for (final indicator in apiIndicators) {
      if (lowerContent.contains(indicator)) {
        matches++;
      }
    }
    
    return matches >= 5; // If 5+ API indicators found, treat as API log
  }
  // Error level keywords
  static const Map<String, String> _errorLevels = {
    'error': '🔴 ERROR',
    'exception': '🔴 EXCEPTION',
    'critical': '🔴 CRITICAL',
    'fatal': '🔴 FATAL',
    'fail': '🟠 FAILURE',
    'warning': '🟡 WARNING',
    'warn': '🟡 WARN',
    'debug': '🔵 DEBUG',
    'info': '⚪ INFO',
    'trace': '⚪ TRACE',
  };

  // Pattern detection keywords
  static const Map<String, String> _patterns = {
    'timeout': '⏱️ TIMEOUT',
    'connection': '🔌 CONNECTION',
    'database': '🗄️ DATABASE',
    'api': '🌐 API',
    'auth': '🔐 AUTH',
    'permission': '🔒 PERMISSION',
    'memory': '💾 MEMORY',
    'cpu': '⚙️ CPU',
    'disk': '💿 DISK',
    'network': '📡 NETWORK',
    'crash': '💥 CRASH',
    'hang': '⏸️ HANG',
    'performance': '📊 PERFORMANCE',
  };

  /// Parse log level from text
  static String getLogLevel(String text) {
    final lowerText = text.toLowerCase();
    for (final entry in _errorLevels.entries) {
      if (lowerText.contains(entry.key)) {
        return entry.value;
      }
    }
    return '◯ UNKNOWN';
  }

  /// Detect patterns in log line
  static List<String> detectPatterns(String text) {
    final lowerText = text.toLowerCase();
    final patterns = <String>[];
    
    for (final entry in _patterns.entries) {
      if (lowerText.contains(entry.key)) {
        patterns.add(entry.value);
      }
    }
    
    return patterns;
  }

  /// Analyze entire log content and return structured analysis
  static LogAnalysisResult analyzeLog(String content) {
    final lines = content.split('\n');
    final errors = <String>[];
    final warnings = <String>[];
    final patterns = <String, int>{};
    final timeline = <String>[];
    int errorCount = 0;
    int warningCount = 0;
    int infoCount = 0;

    for (final line in lines) {
      if (line.trim().isEmpty) continue;

      final level = getLogLevel(line);
      if (level.contains('ERROR') || level.contains('EXCEPTION') || level.contains('CRITICAL') || level.contains('FATAL')) {
        errorCount++;
        errors.add(line);
      } else if (level.contains('WARN') || level.contains('FAILURE')) {
        warningCount++;
        warnings.add(line);
      } else if (level.contains('INFO') || level.contains('DEBUG')) {
        infoCount++;
      }

      // Pattern detection
      final detectedPatterns = detectPatterns(line);
      for (final pattern in detectedPatterns) {
        patterns[pattern] = (patterns[pattern] ?? 0) + 1;
      }

      // Timeline extraction
      final timestamp = _extractTimestamp(line);
      if (timestamp.isNotEmpty) {
        timeline.add(timestamp);
      }
    }

    return LogAnalysisResult(
      totalLines: lines.length,
      errorCount: errorCount,
      warningCount: warningCount,
      infoCount: infoCount,
      errors: errors.take(10).toList(), // Top 10 errors
      warnings: warnings.take(10).toList(), // Top 10 warnings
      detectedPatterns: patterns,
      timeline: timeline,
      summary: _generateSummary(errorCount, warningCount, infoCount, patterns),
    );
  }

  /// Intelligent search with semantic understanding
  static SearchResult intelligentSearch(String query, String content) {
    final lines = content.split('\n');
    final results = <SearchResultItem>[];
    final queryLower = query.toLowerCase();
    
    // Keywords for semantic understanding
    final errorKeywords = ['error', 'exception', 'fail', 'critical', 'fatal'];
    final warningKeywords = ['warning', 'warn', 'issue', 'problem'];
    final isErrorSearch = errorKeywords.any((kw) => queryLower.contains(kw));
    final isWarningSearch = warningKeywords.any((kw) => queryLower.contains(kw));

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lowerLine = line.toLowerCase();

      // Exact match
      if (lowerLine.contains(queryLower)) {
        results.add(SearchResultItem(
          lineNumber: i + 1,
          content: line,
          matchType: 'Exact Match',
          relevance: 1.0,
          context: _getContext(lines, i),
        ));
      }
      // Semantic match for error/warning queries
      else if (isErrorSearch && getLogLevel(line).contains('ERROR')) {
        results.add(SearchResultItem(
          lineNumber: i + 1,
          content: line,
          matchType: 'Error Related',
          relevance: 0.8,
          context: _getContext(lines, i),
        ));
      } else if (isWarningSearch && getLogLevel(line).contains('WARN')) {
        results.add(SearchResultItem(
          lineNumber: i + 1,
          content: line,
          matchType: 'Warning Related',
          relevance: 0.7,
          context: _getContext(lines, i),
        ));
      }
    }

    // Sort by relevance
    results.sort((a, b) => b.relevance.compareTo(a.relevance));

    return SearchResult(
      query: query,
      totalMatches: results.length,
      results: results.take(50).toList(), // Top 50 results
      suggestedKeywords: _suggestKeywords(query),
    );
  }

  /// Extract timestamp from log line
  static String _extractTimestamp(String line) {
    // Common timestamp patterns
    final patterns = [
      RegExp(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}'), // ISO format
      RegExp(r'\d{2}:\d{2}:\d{2}'), // HH:MM:SS
      RegExp(r'\[\d{4}-\d{2}-\d{2}'), // [YYYY-MM-DD
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(line);
      if (match != null) {
        return match.group(0) ?? '';
      }
    }
    return '';
  }

  /// Generate summary of log analysis
  static String _generateSummary(int errors, int warnings, int info, Map<String, int> patterns) {
    final buffer = StringBuffer();
    buffer.writeln('📊 LOG ANALYSIS SUMMARY');
    buffer.writeln('─' * 40);
    buffer.writeln('🔴 Errors:   $errors');
    buffer.writeln('🟡 Warnings: $warnings');
    buffer.writeln('⚪ Info:     $info');
    
    if (patterns.isNotEmpty) {
      buffer.writeln('\n🔍 Top Patterns:');
      final topPatterns = patterns.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      for (final entry in topPatterns.take(5)) {
        buffer.writeln('  ${entry.key}: ${entry.value}x');
      }
    }

    // Risk assessment
    if (errors > 10) {
      buffer.writeln('\n⚠️ RISK LEVEL: HIGH - Multiple errors detected');
    } else if (errors > 5) {
      buffer.writeln('\n⚠️ RISK LEVEL: MEDIUM - Several errors present');
    } else if (errors > 0) {
      buffer.writeln('\n⚠️ RISK LEVEL: LOW - Few errors detected');
    } else {
      buffer.writeln('\n✅ RISK LEVEL: GOOD - No errors found');
    }

    return buffer.toString();
  }

  /// Get context around a line
  static String _getContext(List<String> lines, int index) {
    final start = (index - 1).clamp(0, lines.length - 1);
    final end = (index + 1).clamp(0, lines.length - 1);
    
    return [
      if (start < index) '  ${lines[start]}',
      '→ ${lines[index]}',
      if (end > index) '  ${lines[end]}',
    ].join('\n');
  }

  /// Suggest keywords for search refinement
  static List<String> _suggestKeywords(String query) {
    final suggestions = <String>[];
    
    if (query.toLowerCase().contains('error')) {
      suggestions.addAll(['exception', 'critical', 'fatal', 'stacktrace']);
    }
    if (query.toLowerCase().contains('warning')) {
      suggestions.addAll(['warn', 'issue', 'problem', 'deprecated']);
    }
    if (query.toLowerCase().contains('timeout')) {
      suggestions.addAll(['connection', 'slow', 'delay', 'hang']);
    }
    if (query.toLowerCase().contains('database')) {
      suggestions.addAll(['query', 'connection', 'transaction', 'sql']);
    }

    return suggestions;
  }

  /// Export analysis results as formatted text
  static String exportAnalysis(LogAnalysisResult result) {
    final buffer = StringBuffer();
    buffer.writeln('═' * 50);
    buffer.writeln('LOG ANALYSIS REPORT');
    buffer.writeln('═' * 50);
    buffer.writeln();
    buffer.writeln(result.summary);
    buffer.writeln();
    buffer.writeln('═' * 50);
    
    if (result.errors.isNotEmpty) {
      buffer.writeln('\n🔴 TOP ERRORS:');
      buffer.writeln('─' * 50);
      for (int i = 0; i < result.errors.length && i < 5; i++) {
        buffer.writeln('${i + 1}. ${result.errors[i]}');
      }
    }

    if (result.warnings.isNotEmpty) {
      buffer.writeln('\n🟡 TOP WARNINGS:');
      buffer.writeln('─' * 50);
      for (int i = 0; i < result.warnings.length && i < 5; i++) {
        buffer.writeln('${i + 1}. ${result.warnings[i]}');
      }
    }

    buffer.writeln('\n═' * 50);
    return buffer.toString();
  }
}

/// Model for log analysis results
class LogAnalysisResult {
  final int totalLines;
  final int errorCount;
  final int warningCount;
  final int infoCount;
  final List<String> errors;
  final List<String> warnings;
  final Map<String, int> detectedPatterns;
  final List<String> timeline;
  final String summary;

  LogAnalysisResult({
    required this.totalLines,
    required this.errorCount,
    required this.warningCount,
    required this.infoCount,
    required this.errors,
    required this.warnings,
    required this.detectedPatterns,
    required this.timeline,
    required this.summary,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'totalLines': totalLines,
    'errorCount': errorCount,
    'warningCount': warningCount,
    'infoCount': infoCount,
    'errors': errors,
    'warnings': warnings,
    'detectedPatterns': detectedPatterns,
    'timeline': timeline,
    'summary': summary,
  };
}

/// Model for search results
class SearchResult {
  final String query;
  final int totalMatches;
  final List<SearchResultItem> results;
  final List<String> suggestedKeywords;

  SearchResult({
    required this.query,
    required this.totalMatches,
    required this.results,
    required this.suggestedKeywords,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'query': query,
    'totalMatches': totalMatches,
    'results': results.map((r) => r.toJson()).toList(),
    'suggestedKeywords': suggestedKeywords,
  };
}

/// Model for individual search result
class SearchResultItem {
  final int lineNumber;
  final String content;
  final String matchType;
  final double relevance; // 0.0 to 1.0
  final String context;

  SearchResultItem({
    required this.lineNumber,
    required this.content,
    required this.matchType,
    required this.relevance,
    required this.context,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'lineNumber': lineNumber,
    'content': content,
    'matchType': matchType,
    'relevance': relevance,
    'context': context,
  };
}
