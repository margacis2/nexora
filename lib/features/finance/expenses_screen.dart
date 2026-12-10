import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Offline expense & income tracker with category totals and CSV export.
class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  static const _categories = [
    'Food',
    'Transport',
    'Housing',
    'Utilities',
    'Shopping',
    'Health',
    'Salary',
    'General',
  ];

  Future<void> _addEntry() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var category = 'Food';
    var isIncome = false;

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Log Transaction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Expense')),
                    ButtonSegment(value: true, label: Text('Income')),
                  ],
                  selected: {isIncome},
                  onSelectionChanged: (s) =>
                      setModalState(() => isIncome = s.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount (USD)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in _categories)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final amount = double.tryParse(amountCtrl.text.trim());
    final note = noteCtrl.text.trim();
    titleCtrl.dispose();
    amountCtrl.dispose();
    noteCtrl.dispose();
    if (save != true || title.isEmpty || amount == null || amount <= 0) return;

    final now = DateTime.now().toUtc();
    await ref.read(appDatabaseProvider).into(
          ref.read(appDatabaseProvider).expenseEntries,
        ).insert(
          ExpenseEntriesCompanion.insert(
            title: title,
            amount: amount,
            category: category,
            isIncome: Value(isIncome),
            note: Value(note),
            occurredAt: now,
            createdAt: now,
          ),
        );
  }

  Future<void> _exportCsv(List<ExpenseEntry> entries) async {
    final buf = StringBuffer('date,type,category,title,amount,currency,note\n');
    for (final e in entries) {
      final type = e.isIncome ? 'income' : 'expense';
      final safeTitle = e.title.replaceAll('"', '""');
      final safeNote = e.note.replaceAll('"', '""');
      buf.writeln(
        '${e.occurredAt.toIso8601String()},$type,${e.category},"$safeTitle",${e.amount.toStringAsFixed(2)},${e.currency},"$safeNote"',
      );
    }
    final docs = await getApplicationDocumentsDirectory();
    final outDir = Directory(p.join(docs.path, 'exports', 'finance'));
    await outDir.create(recursive: true);
    final file = File(p.join(outDir.path, 'nexora_expenses.csv'));
    await file.writeAsString(buf.toString());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported CSV -> ${file.path}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final stream = (db.select(db.expenseEntries)
          ..orderBy([
            (t) => OrderingTerm(expression: t.occurredAt, mode: OrderingMode.desc),
          ]))
        .watch();

    return StreamBuilder<List<ExpenseEntry>>(
      stream: stream,
      builder: (context, snap) {
        final items = snap.data ?? const <ExpenseEntry>[];
        var income = 0.0;
        var spent = 0.0;
        final byCategory = <String, double>{};
        for (final e in items) {
          if (e.isIncome) {
            income += e.amount;
          } else {
            spent += e.amount;
            byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
          }
        }
        final balance = income - spent;

        return NexoraScaffold(
          moduleId: 'expenses',
          title: 'Expense Tracker',
          subtitle: 'Private local ledger & CSV export',
          actions: [
            IconButton(
              tooltip: 'Export CSV',
              onPressed: items.isEmpty ? null : () => _exportCsv(items),
              icon: const Icon(Icons.download_outlined),
            ),
          ],
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addEntry,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add'),
          ),
          body: SafeArea(
            child: ResponsivePageContainer(
              child: ListView(
                padding: const EdgeInsets.only(
                  top: 8,
                  bottom: 84,
                ),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                      child: Wrap(
                        spacing: 24,
                        runSpacing: 12,
                        children: [
                          _SummaryMetric(
                            label: 'Net Balance',
                            value: '\$${balance.toStringAsFixed(2)}',
                            color: balance >= 0
                                ? NexoraTokens.successGreen
                                : Theme.of(context).colorScheme.error,
                          ),
                          _SummaryMetric(
                            label: 'Income',
                            value: '+\$${income.toStringAsFixed(2)}',
                            color: NexoraTokens.successGreen,
                          ),
                          _SummaryMetric(
                            label: 'Expenses',
                            value: '-\$${spent.toStringAsFixed(2)}',
                            color: Theme.of(context).colorScheme.tertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (byCategory.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Spending by Category',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            for (final entry in byCategory.entries)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(entry.key),
                                        Text('\$${entry.value.toStringAsFixed(2)}'),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    LinearProgressIndicator(
                                      value: spent > 0 ? entry.value / spent : 0,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    const NexoraEmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'No transactions logged',
                      message:
                          'Track offline expenses and income locally with CSV export.',
                    )
                  else
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final e = items[idx];
                          return ListTile(
                            leading: Icon(
                              e.isIncome
                                  ? Icons.arrow_downward_rounded
                                  : Icons.arrow_upward_rounded,
                              color: e.isIncome
                                  ? NexoraTokens.successGreen
                                  : Theme.of(context).colorScheme.tertiary,
                            ),
                            title: Text(e.title),
                            subtitle: Text(
                              '${e.category} • ${DateFormat('yMMMd').format(e.occurredAt.toLocal())}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${e.isIncome ? '+' : '-'}\$${e.amount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete entry',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => (db.delete(db.expenseEntries)
                                        ..where((t) => t.id.equals(e.id)))
                                      .go(),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}
