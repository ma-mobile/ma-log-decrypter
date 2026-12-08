import 'package:flutter/material.dart';
import '../services/ai_log_analyzer.dart';

/// AI Log Analysis Widget
/// Provides intelligent analysis UI for log files
class AILogAnalysisWidget extends StatefulWidget {
  final String logContent;
  final VoidCallback? onClose;

  const AILogAnalysisWidget({
    super.key,
    required this.logContent,
    this.onClose,
  });

  @override
  State<AILogAnalysisWidget> createState() => _AILogAnalysisWidgetState();
}

class _AILogAnalysisWidgetState extends State<AILogAnalysisWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late LogAnalysisResult _analysisResult;
  late TextEditingController _searchController;
  SearchResult? _searchResult;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController = TextEditingController();
    _analyzeLog();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _analyzeLog() {
    setState(() => _isLoading = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      _analysisResult = AILogAnalyzer.analyzeLog(widget.logContent);
      setState(() => _isLoading = false);
    });
  }

  void _performSearch() {
    final query = _searchController.text;
    if (query.isEmpty) {
      setState(() => _searchResult = null);
      return;
    }

    setState(() => _isLoading = true);
    Future.delayed(const Duration(milliseconds: 200), () {
      _searchResult =
          AILogAnalyzer.intelligentSearch(query, widget.logContent);
      _tabController.animateTo(2); // Switch to search results tab
      setState(() => _isLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.analytics, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    const Text(
                      'AI Log Analyzer',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: widget.onClose,
                  tooltip: 'Close analysis',
                ),
              ],
            ),
          ),

          // Intelligent Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchBar(
              controller: _searchController,
              hintText:
                  'Search logs intelligently... (error, warning, timeout, etc.)',
              leading: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(Icons.search, color: colorScheme.primary),
              ),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchResult = null);
                    },
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilledButton.icon(
                    onPressed: _performSearch,
                    icon: const Icon(Icons.search),
                    label: const Text('Search'),
                  ),
                ),
              ],
              onSubmitted: (_) => _performSearch(),
            ),
          ),

          // Tab Bar
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(icon: Icon(Icons.dashboard), text: 'Summary'),
              Tab(icon: Icon(Icons.bug_report), text: 'Issues'),
              Tab(icon: Icon(Icons.search), text: 'Search'),
            ],
          ),

          // Content
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text('Analyzing log file...'),
                      ],
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSummaryTab(),
                      _buildIssuesTab(),
                      _buildSearchTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTab() {
    final colorScheme = Theme.of(context).colorScheme;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Text
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Text(
              _analysisResult.summary,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Stats Grid
          GridView(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildStatCard(
                '📊',
                'Total Lines',
                _analysisResult.totalLines.toString(),
              ),
              _buildStatCard(
                '🔴',
                'Errors',
                _analysisResult.errorCount.toString(),
              ),
              _buildStatCard(
                '🟡',
                'Warnings',
                _analysisResult.warningCount.toString(),
              ),
              _buildStatCard(
                '⚪',
                'Info',
                _analysisResult.infoCount.toString(),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Patterns
          if (_analysisResult.detectedPatterns.isNotEmpty) ...[
            const Text(
              'Detected Patterns',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry
                    in _analysisResult.detectedPatterns.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value))
                      ..take(10))
                  Chip(
                    label: Text('${entry.key} (${entry.value}x)'),
                    avatar: const Icon(Icons.label_outline, size: 16),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIssuesTab() {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_analysisResult.errors.isNotEmpty) ...[
            Text(
              '🔴 Errors (${_analysisResult.errors.length})',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _analysisResult.errors.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _analysisResult.errors[index],
                    style: const TextStyle(fontSize: 12),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
          if (_analysisResult.warnings.isNotEmpty) ...[
            Text(
              '🟡 Warnings (${_analysisResult.warnings.length})',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _analysisResult.warnings.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _analysisResult.warnings[index],
                    style: const TextStyle(fontSize: 12),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
          if (_analysisResult.errors.isEmpty &&
              _analysisResult.warnings.isEmpty) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 48,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    const Text('✅ No errors or warnings found!'),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchTab() {
    final colorScheme = Theme.of(context).colorScheme;

    if (_searchResult == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search,
                size: 48,
                color: colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              const Text('Enter a search query to get started'),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Info
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Found ${_searchResult!.totalMatches} matches for "${_searchResult!.query}"',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Results
          if (_searchResult!.results.isNotEmpty)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _searchResult!.results.length,
              itemBuilder: (context, index) {
                final result = _searchResult!.results[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ExpansionTile(
                    title: Row(
                      children: [
                        Chip(
                          label: Text(
                            '${(result.relevance * 100).toStringAsFixed(0)}%',
                            style: const TextStyle(fontSize: 11),
                          ),
                          backgroundColor:
                              _getRelevanceColor(result.relevance),
                        ),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(result.matchType),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Line ${result.lineNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      result.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: Text(
                            result.context,
                            style: const TextStyle(
                              fontSize: 11,
                              fontFamily: 'Courier',
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            )
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No results found for "${_searchResult!.query}"',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              ),
            ),

          // Suggested Keywords
          if (_searchResult!.suggestedKeywords.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              '💡 Try searching for:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final keyword in _searchResult!.suggestedKeywords)
                  ActionChip(
                    label: Text(keyword),
                    onPressed: () {
                      _searchController.text = keyword;
                      _performSearch();
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(String emoji, String label, String value) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            emoji,
            style: const TextStyle(fontSize: 28),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getRelevanceColor(double relevance) {
    if (relevance >= 0.9) return Colors.green;
    if (relevance >= 0.7) return Colors.orange;
    return Colors.grey;
  }
}
