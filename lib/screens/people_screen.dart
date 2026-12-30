import '../utils/money.dart';
import '../widgets/common.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/account_provider.dart';
import '../providers/people_provider.dart';
import '../widgets/expense_tile.dart';

part 'people_forms.dart';

String day(DateTime d) => DateFormat('d MMM yyyy').format(d);

void _open(BuildContext c, Widget w) =>
    Navigator.of(c, rootNavigator: true).push(MaterialPageRoute(builder: (_) => w));

void _say(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

Future<bool> _confirm(BuildContext c, String title, String body, String action) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(title: Text(title), content: SingleChildScrollView(child: Text(body)), actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(d, true),
          style: action == 'Delete' ? TextButton.styleFrom(foregroundColor: Theme.of(d).colorScheme.error) : null,
          child: Text(action),
        ),
      ]),
    ) ??
    false;

Widget _totals(BuildContext c, int receive, int pay) {
  Widget card(String label, int v, Color color) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SectionLabel(label),
              Text(formatMoney(v / 100), style: Theme.of(c).textTheme.titleLarge?.copyWith(color: color)),
            ]),
          ),
        ),
      );
  return Row(children: [
    card('To receive', receive, c.appColors.success),
    card('To pay', pay, Theme.of(c).colorScheme.onSurface),
  ]);
}

Future<void> _editPerson(BuildContext context, [Person? person]) async {
  final name = TextEditingController(text: person?.name ?? '');
  final notes = TextEditingController(text: person?.notes ?? '');
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(person == null ? 'Add person' : 'Edit person'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Name')),
        const SizedBox(height: 12),
        TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes (optional)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save')),
      ],
    ),
  );
  if (ok == true && name.text.trim().isNotEmpty && context.mounted) {
    await context.read<PeopleProvider>().savePerson(person?.id, name.text.trim(), notes.text.trim());
  }
}

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});
  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  String query = '';
  int filter = 0; // index into _filters
  static const _filters = ['All', 'Owe me', 'I owe', 'Settled'];

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: SectionLabel('Show')),
              for (final (i, label) in _filters.indexed)
                RadioListTile<int>(
                  title: Text(label),
                  value: i,
                  groupValue: filter,
                  onChanged: (v) {
                    setState(() => filter = v!);
                    Navigator.pop(sheetContext);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PeopleProvider>();
    if (!p.isLoaded) return const Center(child: CircularProgressIndicator());
    final list = p.people.where((x) {
      final get = p.outstanding(true, x.id), pay = p.outstanding(false, x.id);
      final match = [!x.archived, get > 0, pay > 0, get == 0 && pay == 0][filter];
      return match && x.name.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
          ScreenHeader(
            title: 'People',
            action: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Filter',
                  onPressed: _openFilters,
                  icon: Badge(isLabelVisible: filter != 0, label: const Text('1'), child: const Icon(Icons.tune_rounded)),
                ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: () => _open(context, const AddLoanScreen()),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: _totals(context, p.outstanding(true), p.outstanding(false))),
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(hintText: 'Search by name', prefixIcon: Icon(Icons.search)))),
        const SizedBox(height: 8),
        if (filter != 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(label: Text(_filters[filter]), onDeleted: () => setState(() => filter = 0)),
            ),
          ),
        if (list.isEmpty)
          p.people.isEmpty
              ? EmptyState(
                  icon: Icons.people_outline,
                  title: 'No people yet',
                  message: 'Track money you lend or borrow.',
                  actionLabel: 'Add record',
                  onAction: () => _open(context, const AddLoanScreen()),
                )
              : const EmptyState(
                  icon: Icons.search_off,
                  title: 'No one found',
                  message: 'Try a different name or filter.',
                ),
        for (final x in list)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
            leading: IconBadge(text: x.name.characters.first.toUpperCase(), color: Theme.of(context).colorScheme.onSurface),
            title: Text(x.name),
            subtitle: Text([
              if (p.outstanding(true, x.id) > 0) 'To receive ${formatMoney((p.outstanding(true, x.id)) / 100)}',
              if (p.outstanding(false, x.id) > 0) 'To pay ${formatMoney((p.outstanding(false, x.id)) / 100)}',
              if (p.outstanding(true, x.id) + p.outstanding(false, x.id) == 0) x.archived ? 'Archived' : 'Settled',
            ].join('\n')),
            onTap: () => _open(context, PersonScreen(x.id)),
          )),
      ]),
      ),
    );
  }
}

class PersonScreen extends StatelessWidget {
  final String id;
  const PersonScreen(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PeopleProvider>();
    final matches = p.people.where((x) => x.id == id);
    if (matches.isEmpty) return const Scaffold();
    final person = matches.first;

    // Loans and repayments in one history, newest first.
    final history = <(DateTime, Loan, Repayment?)>[
      for (final l in p.loansOf(id)) ...[
        (l.date, l, null),
        for (final r in p.repaymentsOf(l.id)) (r.date, l, r),
      ]
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    return Scaffold(
      appBar: AppBar(title: Text(person.name), actions: [
        IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _editPerson(context, person)),
        IconButton(
          tooltip: 'Delete or archive',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final empty = p.loansOf(id).isEmpty;
            if (!await _confirm(context, empty ? 'Delete person?' : 'Archive person?',
                empty ? 'This cannot be undone.' : 'Their history is kept.', empty ? 'Delete' : 'Archive')) return;
            final error = await p.removePerson(id);
            if (!context.mounted) return;
            error == null ? Navigator.pop(context) : _say(context, error);
          },
        ),
      ]),
      body: SafeArea(top: false, child: ListView(padding: const EdgeInsets.all(16), children: [
        if (person.notes.isNotEmpty) Text(person.notes),
        _totals(context, p.outstanding(true, id), p.outstanding(false, id)),
        for (final (label, value) in [
          ('Total lent', p.original(true, id)),
          ('Received back', p.original(true, id) - p.outstanding(true, id)),
          ('Total borrowed', p.original(false, id)),
          ('Repaid', p.original(false, id) - p.outstanding(false, id)),
        ])
          ListTile(dense: true, title: Text(label), trailing: Text(formatMoney(value / 100))),
        Wrap(spacing: 8, children: [
          FilledButton(onPressed: () => _open(context, LoanForm(personId: id, lent: true)), child: const Text('Money lent')),
          OutlinedButton(onPressed: () => _open(context, LoanForm(personId: id, lent: false)), child: const Text('Money borrowed')),
        ]),
        const Divider(height: 32),
        const SectionLabel('History'),
        if (history.isEmpty) const Text('No records yet'),
        for (final (date, l, r) in history)
          Card(child: ListTile(
            title: Text(r == null ? l.description : '${l.lent ? 'Received' : 'Repaid'}: ${l.description}'),
            subtitle: Text('${r == null ? (l.lent ? 'Lent' : 'Borrowed') : 'Repayment'}, ${day(date)}'
                '${r == null ? (p.remaining(l) == 0 ? ', settled' : ', ${formatMoney((p.remaining(l)) / 100)} left') : ''}'),
            // Green only for money coming in.
            trailing: Text(
              formatMoney((r?.amount ?? l.amount) / 100),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: (r == null ? !l.lent : l.lent) ? context.appColors.success : null,
                  ),
            ),
            onTap: () => _open(context, LoanScreen(l.id)),
          )),
      ])),
    );
  }
}

class LoanScreen extends StatelessWidget {
  final String id;
  const LoanScreen(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PeopleProvider>();
    final wallets = context.watch<AccountProvider>();
    final matches = p.loans.where((l) => l.id == id);
    if (matches.isEmpty) return const Scaffold();
    final l = matches.first;
    final paid = p.repaymentsOf(id);
    Widget row(String a, String b) => ListTile(dense: true, title: Text(a), subtitle: Text(b));

    return Scaffold(
      appBar: AppBar(title: Text(l.description), actions: [
        IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _open(context, LoanForm(personId: l.personId, lent: l.lent, existing: l))),
        IconButton(
          tooltip: 'Delete',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final list = paid.map((r) => '\n${formatMoney(r.amount / 100)} on ${day(r.date)} (${wallets.fallback(r.walletId).name})').join();
            if (!await _confirm(context, 'Delete record?',
                'The ${formatMoney(l.amount / 100)} wallet change is reversed.${paid.isEmpty ? '' : '\nThese repayments are also deleted and reversed:$list'}', 'Delete')) return;
            await p.deleteLoan(l);
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ]),
      body: SafeArea(top: false, child: ListView(children: [
        row('Type', l.lent ? 'Lent' : 'Borrowed'),
        row('Original amount', formatMoney(l.amount / 100)),
        row(l.lent ? 'Received back' : 'Repaid', formatMoney((p.repaid(id)) / 100)),
        row('Outstanding', p.remaining(l) == 0 ? 'Settled' : formatMoney((p.remaining(l)) / 100)),
        row('Wallet', wallets.fallback(l.walletId).name),
        row('Date', day(l.date)),
        if (l.dueDate != null) row('Expected repayment', day(l.dueDate!)),
        if (l.notes.isNotEmpty) row('Notes', l.notes),
        if (p.remaining(l) > 0)
          Padding(
              padding: const EdgeInsets.all(16),
              child: PrimaryButton(label: 'Add repayment', onPressed: () => _open(context, RepaymentForm(l)))),
        const Divider(),
        const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 8), child: SectionLabel('Repayment history')),
        if (paid.isEmpty) const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('None yet')),
        for (final r in paid)
          ListTile(
            title: Text(formatMoney(r.amount / 100)),
            subtitle: Text('${day(r.date)}, ${wallets.fallback(r.walletId).name}${r.note.isEmpty ? '' : '\n${r.note}'}'),
            onTap: () => _open(context, RepaymentForm(l, existing: r)),
            trailing: IconButton(
              tooltip: 'Delete repayment',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await _confirm(context, 'Delete repayment?', 'The wallet change is reversed.', 'Delete')) {
                  await p.deleteRepayment(l, r);
                }
              },
            ),
          ),
      ])),
    );
  }
}
