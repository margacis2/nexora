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
/// currency conversion.
class ConverterScreen extends ConsumerStatefulWidget {
  const ConverterScreen({super.key});

  @override
  ConsumerState<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends ConsumerState<ConverterScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final TextEditingController _inputCtrl = TextEditingController(text: '1');

  ConverterCategory _category = ConverterEngine.categories.first;
  late UnitDef _fromUnit;
  late UnitDef _toUnit;
  int _precision = 4;

  // Optional online currency state
  final TextEditingController _currencyInputCtrl =
      TextEditingController(text: '100');
  Map<String, double>? _currencyRates;
  String? _rateTimestamp;
  String? _currencyError;
  bool _fetchingRates = false;
  String _fromCurrency = 'USD';
  String _toCurrency = 'EUR';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _fromUnit = _category.units[0];
    _toUnit = _category.units[1];
    _loadCachedCurrencyRates();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _inputCtrl.dispose();
    _currencyInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCachedCurrencyRates() async {
    final db = ref.read(appDatabaseProvider);
    final raw = await db.getSetting('currency_rates_cache');
    if (raw == null || !mounted) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final ratesMap = (decoded['rates'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toDouble()));
      setState(() {
        _currencyRates = ratesMap;
        _rateTimestamp = decoded['date'] as String?;
      });
    } catch (_) {}
  }

  Future<void> _refreshCurrencyRates() async {
    setState(() {
      _fetchingRates = true;
      _currencyError = null;
    });
    try {
      final res = await ConverterEngine.fetchOnlineCurrencyRates(base: 'USD');
      final db = ref.read(appDatabaseProvider);
      await db.setSetting(
        'currency_rates_cache',
        jsonEncode({
          'date': res.date,
          'fetchedAt': DateTime.now().toUtc().toIso8601String(),
          'rates': res.rates,
        }),
      );
      if (mounted) {
        setState(() {
          _currencyRates = res.rates;
          _rateTimestamp = res.date;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _currencyError =
              'Could not fetch live rates (offline or API unreachable).';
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

  String _formatNumber(double value) {
    final fixed = value.toStringAsFixed(_precision);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Universal Converter'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Offline Units (13)'),
            Tab(text: 'Currency (Optional)'),
          ],
        ),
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
                          final swapButton = IconButton.filledTonal(
                            tooltip: 'Swap units',
                            onPressed: () {
                              setState(() {
                                final tmp = _fromUnit;
                                _fromUnit = _toUnit;
                                _toUnit = tmp;
                              });
                            },
                            icon: const Icon(Icons.swap_horiz_rounded),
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

                          if (constraints.maxWidth < 460) {
                            return Column(
                              children: [
                                fromDropdown,
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: swapButton,
                                ),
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

            // Optional online currency tab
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Optional Online Exchange Rates',
                                  style: theme.textTheme.titleMedium,
                                ),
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
                            _rateTimestamp == null
                                ? 'No cached exchange rates yet. Tap Update when online to fetch public ECB reference rates.'
                                : 'Reference date: $_rateTimestamp (cached data — never treated as real-time market feed).',
                            style: theme.textTheme.bodySmall,
                          ),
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
                  const SizedBox(height: NexoraTokens.spaceMd),
                  if (_currencyRates != null) ...[
                    TextField(
                      controller: _currencyInputCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Amount'),
                    ),
                    const SizedBox(height: NexoraTokens.spaceMd),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _fromCurrency,
                            decoration: const InputDecoration(labelText: 'From'),
                            items: [
                              for (final code in _currencyRates!.keys.toList()
                                ..sort())
                                DropdownMenuItem(value: code, child: Text(code)),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _fromCurrency = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _toCurrency,
                            decoration: const InputDecoration(labelText: 'To'),
                            items: [
                              for (final code in _currencyRates!.keys.toList()
                                ..sort())
                                DropdownMenuItem(value: code, child: Text(code)),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _toCurrency = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: NexoraTokens.spaceMd),
                    Builder(
                      builder: (context) {
                        final amount =
                            double.tryParse(_currencyInputCtrl.text.trim()) ??
                                0;
                        final fromRate = _currencyRates![_fromCurrency] ?? 1.0;
                        final toRate = _currencyRates![_toCurrency] ?? 1.0;
                        final converted = (amount / fromRate) * toRate;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                            child: Text(
                              '${converted.toStringAsFixed(2)} $_toCurrency',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
