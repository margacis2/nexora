import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../core/search/universal_search_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Local-first unified search across modules, mini-apps, notes, events,
/// expenses, bookmarks, saved places, and recent activities.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  SearchResultCategory? _categoryFilter;
  List<UniversalSearchResult> _results = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _runSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      _runSearch(value);
    });
  }

  Future<void> _runSearch(String query) async {
    setState(() => _loading = true);
    final service = ref.read(universalSearchServiceProvider);
    final hits = await service.search(query, categoryFilter: _categoryFilter);
    if (!mounted) return;
    setState(() {
      _results = hits;
      _loading = false;
    });
  }

  IconData _iconForCategory(SearchResultCategory cat) {
    return switch (cat) {
      SearchResultCategory.module => Icons.apps_rounded,
      SearchResultCategory.miniApp => Icons.widgets_outlined,
      SearchResultCategory.note => Icons.sticky_note_2_outlined,
      SearchResultCategory.calendar => Icons.calendar_today_outlined,
      SearchResultCategory.expense => Icons.receipt_long_outlined,
      SearchResultCategory.bookmark => Icons.bookmark_outline_rounded,
      SearchResultCategory.map => Icons.place_outlined,
      SearchResultCategory.activity => Icons.history_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return NexoraScaffold(
      title: 'Universal Search',
      subtitle: 'Private on-device index',
      showModuleIcon: false,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: StatusBadge(
            label: 'On-Device',
            icon: Icons.shield_outlined,
            color: theme.colorScheme.secondary,
          ),
        ),
      ],
      body: SafeArea(
        bottom: false,
        child: ResponsivePageContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: NexoraShapes.spaceSm),
              TextField(
                controller: _controller,
                onChanged: _onQueryChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText:
                      'Search mini-apps, notes, events, expenses, bookmarks...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear query',
                          onPressed: () {
                            _controller.clear();
                            _runSearch('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: NexoraShapes.spaceSm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: NexoraChip(
                        label: 'All',
                        selected: _categoryFilter == null,
                        onSelected: () {
                          setState(() => _categoryFilter = null);
                          _runSearch(_controller.text);
                        },
                      ),
                    ),
                    for (final cat in SearchResultCategory.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: NexoraChip(
                          label: cat.label,
                          selected: _categoryFilter == cat,
                          onSelected: () {
                            setState(() => _categoryFilter = cat);
                            _runSearch(_controller.text);
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: NexoraShapes.spaceMd),
              if (_loading) const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: _results.isEmpty && !_loading
                    ? NexoraEmptyState(
                        icon: Icons.search_off_rounded,
                        title: _controller.text.trim().isEmpty
                            ? 'Nothing indexed yet'
                            : 'No local matches found',
                        message: _controller.text.trim().isEmpty
                            ? 'Your notes, events, bookmarks, mini-apps, and recent actions will appear here as you use NEXORA.'
                            : 'Try another keyword or clear category filters.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 108),
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = _results[index];
                          return NexoraTile(
                            title: item.title,
                            subtitle: item.subtitle,
                            leading: Icon(
                              _iconForCategory(item.category),
                              color: theme.colorScheme.primary,
                            ),
                            trailing: StatusBadge(
                              label: item.category.label,
                              icon: _iconForCategory(item.category),
                              color: theme.colorScheme.secondary,
                            ),
                            onTap: () => context.push(item.route),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
