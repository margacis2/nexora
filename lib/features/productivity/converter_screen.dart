import 'dart:convert';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'converter_engine.dart';

/// Offline 13-category Universal Converter + optional timestamped online
/// currency conversion with animated value+unit swap and searchable picker.
class ConverterScreen extends ConsumerStatefulWidget {
  const ConverterScreen({super.key});

  @override
  ConsumerState<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends ConsumerState<ConverterScreen>
    with SingleTickerProviderStateMixin {
  static const _ratesCacheKey = 'currency_rates_cache';
  static const _lastPairKey = 'currency_last_pair';
  static const _favoritePairsKey = 'currency_favorite_pairs';

  late final TabController _tabs;
  final TextEditingController _inputCtrl = TextEditingController(text: '1');

  ConverterCategory _category = ConverterEngine.categories.first;
  late UnitDef _fromUnit;
  late UnitDef _toUnit;
  int _precision = 4;
  double _unitSwapTurns = 0;

  // Currency state (cached + offline reference with explicit staleness notice)
  final TextEditingController _currencyInputCtrl =
      TextEditingController(text: '100');
  Map<String, double> _currencyRates = ConverterEngine.offlineSeedRates;
  String _rateTimestamp = ConverterEngine.offlineSeedDate;
  DateTime? _fetchedAtUtc;
  bool _isOfflineSeed = true;
  String? _currencyError;
  bool _fetchingRates = false;
  String _fromCurrency = 'USD';
  String _toCurrency = 'EUR';
  double _currencySwapTurns = 0;
  List<String> _favoritePairs = const [
    'USD->EUR',
    'USD->INR',
    'USD->GBP',
    'EUR->GBP',
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _fromUnit = _category.units[0];
    _toUnit = _category.units[1];
    _loadCurrencyPreferencesAndCache();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _inputCtrl.dispose();
    _currencyInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCurrencyPreferencesAndCache() async {
    final db = ref.read(appDatabaseProvider);
    final rawCache = await db.getSetting(_ratesCacheKey);
    final rawPair = await db.getSetting(_lastPairKey);
    final rawFavs = await db.getSetting(_favoritePairsKey);
    if (!mounted) return;

    setState(() {
      if (rawCache != null) {
        try {
          final decoded = jsonDecode(rawCache) as Map<String, dynamic>;
          final ratesMap = (decoded['rates'] as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, (v as num).toDouble()));
          if (ratesMap.isNotEmpty) {
            _currencyRates = ratesMap;
            _rateTimestamp =
                (decoded['date'] as String?) ?? ConverterEngine.offlineSeedDate;
            _fetchedAtUtc =
                DateTime.tryParse((decoded['fetchedAt'] as String?) ?? '');
            _isOfflineSeed = false;
          }
        } catch (_) {}
      }
      if (rawPair != null && rawPair.contains('->')) {
        final parts = rawPair.split('->');
        if (parts.length == 2 &&
            _currencyRates.containsKey(parts[0]) &&
            _currencyRates.containsKey(parts[1])) {
          _fromCurrency = parts[0];
          _toCurrency = parts[1];
        }
      }
      if (rawFavs != null) {
        try {
          final decoded = jsonDecode(rawFavs) as List<dynamic>;
          final list = decoded.whereType<String>().toList();
          if (list.isNotEmpty) {
            _favoritePairs = list;
          }
        } catch (_) {}
      }
    });
  }

  Future<void> _saveLastPair() async {
    final db = ref.read(appDatabaseProvider);
    await db.setSetting(_lastPairKey, '$_fromCurrency->$_toCurrency');
  }

  Future<void> _toggleFavoritePair() async {
    final pair = '$_fromCurrency->$_toCurrency';
    final next = List<String>.from(_favoritePairs);
    if (next.contains(pair)) {
      next.remove(pair);
    } else {
      next.insert(0, pair);
    }
    setState(() => _favoritePairs = next);
    await ref
        .read(appDatabaseProvider)
        .setSetting(_favoritePairsKey, jsonEncode(next));
  }

  bool get _isRatesStale {
    if (_isOfflineSeed || _fetchedAtUtc == null) return true;
    return DateTime.now().toUtc().difference(_fetchedAtUtc!) >
        const Duration(hours: 24);
  }

  Future<void> _refreshCurrencyRates() async {
    setState(() {
      _fetchingRates = true;
      _currencyError = null;
    });
    try {
      final res = await ConverterEngine.fetchOnlineCurrencyRates(base: 'USD');
      final now = DateTime.now().toUtc();
      final db = ref.read(appDatabaseProvider);
      await db.setSetting(
        _ratesCacheKey,
        jsonEncode({
          'date': res.date,
          'fetchedAt': now.toIso8601String(),
          'rates': res.rates,
        }),
      );
      if (mounted) {
        setState(() {
          _currencyRates = res.rates;
          _rateTimestamp = res.date;
          _fetchedAtUtc = now;
          _isOfflineSeed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _currencyError =
              'Offline or API unreachable — showing cached reference rates.';
        });
      }
    } finally {
      if (mounted) setState(() => _fetchingRates = false);
    }
  }

  double? get _parsedInput => double.tryParse(_inputCtrl.text.trim());

  double? get _convertedValue {
    final val = _parsedInput;
    if (val == null || !val.isFinite) return null;
    return ConverterEngine.convert(
      categoryId: _category.id,
      fromUnitId: _fromUnit.id,
      toUnitId: _toUnit.id,
      value: val,
    );
  }

  String _formatNumber(double value, {int? precisionOverride}) {
    final p = precisionOverride ?? _precision;
    final fixed = value.toStringAsFixed(p);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  void _swapOfflineUnits() {
    final val = _parsedInput;
    setState(() {
      _unitSwapTurns += 0.5;
      if (val != null && val.isFinite) {
        final swapped = ConverterEngine.swapUnitAndValue(
          categoryId: _category.id,
          fromUnitId: _fromUnit.id,
          toUnitId: _toUnit.id,
          inputValue: val,
        );
        final nextFrom =
            _category.units.firstWhere((u) => u.id == swapped.fromUnitId);
        final nextTo =
            _category.units.firstWhere((u) => u.id == swapped.toUnitId);
        _fromUnit = nextFrom;
        _toUnit = nextTo;
        _inputCtrl.text = _formatNumber(swapped.value, precisionOverride: 10);
      } else {
        final tmp = _fromUnit;
        _fromUnit = _toUnit;
        _toUnit = tmp;
      }
    });
  }

  void _swapCurrencies() {
    final amount = double.tryParse(_currencyInputCtrl.text.trim());
    setState(() {
      _currencySwapTurns += 0.5;
      if (amount != null && amount.isFinite) {
        final swapped = ConverterEngine.swapCurrencyAndAmount(
          amount: amount,
          fromCode: _fromCurrency,
          toCode: _toCurrency,
          rates: _currencyRates,
        );
        _fromCurrency = swapped.fromCode;
        _toCurrency = swapped.toCode;
        _currencyInputCtrl.text =
            _formatNumber(swapped.amount, precisionOverride: 8);
      } else {
        final tmp = _fromCurrency;
        _fromCurrency = _toCurrency;
        _toCurrency = tmp;
      }
    });
    _saveLastPair();
  }

  Future<void> _showCurrencyPicker({required bool isFrom}) async {
    final codes = _currencyRates.keys.toList()..sort();
    // Keep pinned favorites at top, then alphabetical remaining codes.
    final orderedCodes = <String>[
      for (final pin in ConverterEngine.defaultPinnedCurrencies)
        if (codes.contains(pin)) pin,
      for (final c in codes)
        if (!ConverterEngine.defaultPinnedCurrencies.contains(c)) c,
    ];

    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        var filter = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = orderedCodes.where((code) {
              if (filter.isEmpty) return true;
              final info = ConverterEngine.currencyByCode(code);
              return code.toLowerCase().contains(filter) ||
                  (info?.name.toLowerCase().contains(filter) ?? false);
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                left: NexoraTokens.spaceMd,
                right: NexoraTokens.spaceMd,
                bottom: MediaQuery.viewInsetsOf(ctx).bottom + 12,
              ),
              child: SizedBox(
                height: 440,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isFrom ? 'Select Source Currency' : 'Select Target Currency',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      autofocus: false,
                      onChanged: (v) =>
                          setModalState(() => filter = v.trim().toLowerCase()),
                      decoration: const InputDecoration(
                        hintText: 'Search currency code or name (e.g. INR, Euro)...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final code = filtered[idx];
                          final info = ConverterEngine.currencyByCode(code);
                          final isPinned = ConverterEngine
                              .defaultPinnedCurrencies
                              .contains(code);
                          return ListTile(
                            leading: Text(
                              info?.flag ?? '💱',
                              style: const TextStyle(fontSize: 24),
                            ),
                            title: Text('$code — ${info?.name ?? code}'),
                            trailing: isPinned
                                ? const Icon(Icons.push_pin_outlined, size: 16)
                                : null,
                            onTap: () => Navigator.pop(ctx, code),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (chosen == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromCurrency = chosen;
      } else {
        _toCurrency = chosen;
      }
    });
    await _saveLastPair();
  }

  Future<void> _saveRecord({bool favorite = false}) async {
    final input = _parsedInput;
    final output = _convertedValue;
    if (input == null || output == null) return;
    final db = ref.read(appDatabaseProvider);
    await db.into(db.converterRecords).insert(
          ConverterRecordsCompanion.insert(
            category: _category.name,
            fromUnit: _fromUnit.symbol,
            toUnit: _toUnit.symbol,
            inputValue: input,
            outputValue: output,
            isFavorite: Value(favorite),
            createdAt: DateTime.now().toUtc(),
          ),
        );
    if (mounted && favorite) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to favorite conversions.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = ref.watch(appDatabaseProvider);
    final recordsStream = (db.select(db.converterRecords)
          ..orderBy([
            (t) => OrderingTerm(expression: t.isFavorite, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ])
          ..limit(20))
        .watch();

    final result = _convertedValue;
    final currentPair = '$_fromCurrency->$_toCurrency';
    final isPairFavorited = _favoritePairs.contains(currentPair);

    return NexoraScaffold(
      moduleId: 'converter',
      title: 'Universal Converter',
      subtitle: '13 offline categories & optional rates',
      bottom: TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'Offline Units (13)'),
          Tab(text: 'Currency (Optional)'),
        ],
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabs,
          children: [
            // Offline 13-category unit converter
            ListView(
              padding: const EdgeInsets.only(bottom: NexoraTokens.spaceXl),
              children: [
                ResponsivePageContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: NexoraTokens.spaceMd),
                      DropdownButtonFormField<ConverterCategory>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: [
                          for (final c in ConverterEngine.categories)
                            DropdownMenuItem(
                              value: c,
                              child: Text(
                                c.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (cat) {
                          if (cat == null) return;
                          setState(() {
                            _category = cat;
                            _fromUnit = cat.units[0];
                            _toUnit = cat.units[1];
                          });
                        },
                      ),
                      const SizedBox(height: NexoraTokens.spaceMd),
                      TextField(
                        controller: _inputCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Input Value (${_fromUnit.symbol})',
                          errorText: _inputCtrl.text.trim().isNotEmpty &&
                                  _parsedInput == null
                              ? 'Enter a valid numeric value'
                              : null,
                        ),
                      ),
                      const SizedBox(height: NexoraTokens.spaceMd),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final vertical = constraints.maxWidth < 460;
                          final fromDropdown = DropdownButtonFormField<UnitDef>(
                            initialValue: _fromUnit,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'From'),
                            items: [
                              for (final u in _category.units)
                                DropdownMenuItem(
                                  value: u,
                                  child: Text(
                                    '${u.label} (${u.symbol})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (u) {
                              if (u != null) setState(() => _fromUnit = u);
                            },
                          );
                          final swapButton = _AnimatedSwapButton(
                            turns: _unitSwapTurns,
                            vertical: vertical,
                            tooltip: 'Swap units and value',
                            onPressed: _swapOfflineUnits,
                          );
                          final toDropdown = DropdownButtonFormField<UnitDef>(
                            initialValue: _toUnit,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'To'),
                            items: [
                              for (final u in _category.units)
                                DropdownMenuItem(
                                  value: u,
                                  child: Text(
                                    '${u.label} (${u.symbol})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (u) {
                              if (u != null) setState(() => _toUnit = u);
                            },
                          );

                          if (vertical) {
                            return Column(
                              children: [
                                fromDropdown,
                                const SizedBox(height: 8),
                                Center(child: swapButton),
                                const SizedBox(height: 8),
                                toDropdown,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: fromDropdown),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: swapButton,
                              ),
                              Expanded(child: toDropdown),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: NexoraTokens.spaceMd),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    const StatusBadge(
                                      label: '100% Offline',
                                      icon: Icons.offline_pin_outlined,
                                      color: NexoraTokens.successGreen,
                                    ),
                                    Text(
                                      'Precision: $_precision dp',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              SelectableText(
                                result == null
                                    ? '—'
                                    : '${_formatNumber(result)} ${_toUnit.symbol}',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Slider(
                                value: _precision.toDouble(),
                                min: 2,
                                max: 8,
                                divisions: 6,
                                label: '$_precision decimals',
                                onChanged: (v) =>
                                    setState(() => _precision = v.round()),
                              ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilledButton.tonalIcon(
                                    icon: const Icon(Icons.star_outline_rounded),
                                    label: const Text('Save Favorite'),
                                    onPressed: result == null
                                        ? null
                                        : () => _saveRecord(favorite: true),
                                  ),
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.history_rounded),
                                    label: const Text('Log Recent'),
                                    onPressed: result == null
                                        ? null
                                        : () => _saveRecord(favorite: false),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: NexoraTokens.spaceLg),
                      const NexoraSectionHeader(
                        title: 'Favorites & Recent',
                      ),
                      const SizedBox(height: NexoraTokens.spaceSm),
                      StreamBuilder<List<ConverterRecord>>(
                        stream: recordsStream,
                        builder: (context, snap) {
                          final items = snap.data ?? const [];
                          if (items.isEmpty) {
                            return const NexoraEmptyState(
                              icon: Icons.bookmark_border_rounded,
                              title: 'No saved conversions',
                              message:
                                  'Tap Save Favorite or Log Recent to keep quick reference conversions offline.',
                            );
                          }
                          return Card(
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, idx) {
                                final r = items[idx];
                                return ListTile(
                                  leading: Icon(
                                    r.isFavorite
                                        ? Icons.star_rounded
                                        : Icons.history_rounded,
                                    color: r.isFavorite
                                        ? theme.colorScheme.tertiary
                                        : null,
                                  ),
                                  title: Text(
                                    '${_formatNumber(r.inputValue)} ${r.fromUnit} = ${_formatNumber(r.outputValue)} ${r.toUnit}',
                                  ),
                                  subtitle: Text(r.category),
                                  trailing: IconButton(
                                    tooltip: 'Delete record',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => (db
                                            .delete(db.converterRecords)
                                          ..where((t) => t.id.equals(r.id)))
                                        .go(),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Optional online / cached currency tab
            ResponsivePageContainer(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  vertical: NexoraTokens.spaceMd,
                ),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Currency Exchange Rates',
                                style: theme.textTheme.titleMedium,
                              ),
                              FilledButton.tonalIcon(
                                icon: _fetchingRates
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.sync_rounded),
                                label: const Text('Update'),
                                onPressed:
                                    _fetchingRates ? null : _refreshCurrencyRates,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Last updated: $_rateTimestamp',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (_isRatesStale) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.errorContainer
                                    .withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    size: 18,
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _isOfflineSeed
                                          ? 'Offline cached reference rates (not live). Tap Update when online.'
                                          : 'Cached rates may be outdated (>24h). Tap Update for latest ECB reference rates.',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_currencyError != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _currencyError!,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: NexoraTokens.spaceSm),
                  // Pinned Favorite Currency Pairs at top
                  if (_favoritePairs.isNotEmpty) ...[
                    Text('Favorite Pairs', style: theme.textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final pair in _favoritePairs)
                          ActionChip(
                            label: Text(pair.replaceAll('->', ' → ')),
                            onPressed: () {
                              final parts = pair.split('->');
                              if (parts.length == 2) {
                                setState(() {
                                  _fromCurrency = parts[0];
                                  _toCurrency = parts[1];
                                });
                                _saveLastPair();
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: NexoraTokens.spaceMd),
                  ],
                  TextField(
                    controller: _currencyInputCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Amount ($_fromCurrency)',
                    ),
                  ),
                  const SizedBox(height: NexoraTokens.spaceMd),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final vertical = constraints.maxWidth < 460;
                      final fromTile = _CurrencySelectorTile(
                        label: 'From',
                        code: _fromCurrency,
                        onTap: () => _showCurrencyPicker(isFrom: true),
                      );
                      final swapBtn = _AnimatedSwapButton(
                        turns: _currencySwapTurns,
                        vertical: vertical,
                        tooltip: 'Swap currencies and amount',
                        onPressed: _swapCurrencies,
                      );
                      final toTile = _CurrencySelectorTile(
                        label: 'To',
                        code: _toCurrency,
                        onTap: () => _showCurrencyPicker(isFrom: false),
                      );
                      if (vertical) {
                        return Column(
                          children: [
                            fromTile,
                            const SizedBox(height: 8),
                            Center(child: swapBtn),
                            const SizedBox(height: 8),
                            toTile,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: fromTile),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: swapBtn,
                          ),
                          Expanded(child: toTile),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: NexoraTokens.spaceMd),
                  Builder(
                    builder: (context) {
                      final amount =
                          double.tryParse(_currencyInputCtrl.text.trim()) ?? 0;
                      final converted = ConverterEngine.convertCurrency(
                        amount: amount,
                        fromCode: _fromCurrency,
                        toCode: _toCurrency,
                        rates: _currencyRates,
                      );
                      final unitRate = ConverterEngine.convertCurrency(
                        amount: 1,
                        fromCode: _fromCurrency,
                        toCode: _toCurrency,
                        rates: _currencyRates,
                      );
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: SelectableText(
                                      '${converted.toStringAsFixed(2)} $_toCurrency',
                                      style:
                                          theme.textTheme.headlineSmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: isPairFavorited
                                        ? 'Unpin pair'
                                        : 'Pin pair to favorites',
                                    icon: Icon(
                                      isPairFavorited
                                          ? Icons.star_rounded
                                          : Icons.star_border_rounded,
                                      color: isPairFavorited
                                          ? theme.colorScheme.tertiary
                                          : null,
                                    ),
                                    onPressed: _toggleFavoritePair,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '1 $_fromCurrency = ${unitRate.toStringAsFixed(4)} $_toCurrency',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedSwapButton extends StatelessWidget {
  const _AnimatedSwapButton({
    required this.turns,
    required this.vertical,
    required this.tooltip,
    required this.onPressed,
  });

  final double turns;
  final bool vertical;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: AnimatedRotation(
        turns: turns,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: Icon(
          vertical ? Icons.swap_vert_rounded : Icons.swap_horiz_rounded,
        ),
      ),
    );
  }
}

class _CurrencySelectorTile extends StatelessWidget {
  const _CurrencySelectorTile({
    required this.label,
    required this.code,
    required this.onTap,
  });

  final String label;
  final String code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final info = ConverterEngine.currencyByCode(code);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
        ),
        child: Row(
          children: [
            Text(info?.flag ?? '💱', style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$code — ${info?.name ?? code}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
