part of 'people_screen.dart';

int? _paise(String text) {
  final v = double.tryParse(text.replaceAll(',', '').trim());
  return v == null || !v.isFinite || v <= 0 ? null : (v * 100).round();
}

Widget _dateTile(BuildContext c, String label, DateTime? value, ValueChanged<DateTime> onPick,
        {DateTime? first, DateTime? last, VoidCallback? onClear}) =>
    ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(value == null ? 'Not set' : day(value)),
      trailing: onClear != null && value != null
          ? IconButton(tooltip: 'Clear', icon: const Icon(Icons.clear), onPressed: onClear)
          : const Icon(Icons.calendar_today),
      onTap: () async {
        final min = first ?? DateTime(2000), max = last ?? DateTime(2100);
        var start = value ?? DateTime.now();
        if (start.isBefore(min)) start = min;
        if (start.isAfter(max)) start = max;
        final d = await showDatePicker(context: c, initialDate: start, firstDate: min, lastDate: max);
        if (d != null) onPick(d);
      },
    );

Widget _walletPicker(BuildContext c, String label, String? value, ValueChanged<String?> onChanged) {
  final list = c.watch<AccountProvider>().accounts;
  return DropdownButtonFormField<String>(
    value: list.any((a) => a.id == value) ? value : null,
    decoration: InputDecoration(labelText: label),
    items: [for (final a in list) DropdownMenuItem(value: a.id, child: Text('${a.name} (${formatMoney(a.balance)})'))],
    onChanged: onChanged,
  );
}

Widget _field(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        decoration: InputDecoration(labelText: label),
      ),
    );

DateTime _today() => DateUtils.dateOnly(DateTime.now());

class LoanForm extends StatefulWidget {
  final String personId;
  final bool lent;
  final Loan? existing;
  const LoanForm({super.key, required this.personId, required this.lent, this.existing});
  @override
  State<LoanForm> createState() => _LoanFormState();
}

class _LoanFormState extends State<LoanForm> {
  late final old = widget.existing;
  late final amount = TextEditingController(text: old == null ? '' : (old!.amount / 100).toString());
  late final description = TextEditingController(text: old?.description ?? '');
  late final notes = TextEditingController(text: old?.notes ?? '');
  late String? wallet = old?.walletId;
  late DateTime date = old?.date ?? _today();
  late DateTime? due = old?.dueDate;
  bool saving = false;

  Future<void> save() async {
    final paise = _paise(amount.text);
    if (paise == null || wallet == null || description.text.trim().isEmpty) {
      _say(context, 'Enter an amount, wallet and description.');
      return;
    }
    if (due != null && due!.isBefore(date)) {
      _say(context, 'Repayment date cannot be before the record date.');
      return;
    }
    setState(() => saving = true);
    final balance = context.read<AccountProvider>().fallback(wallet!).balance;
    final back = old != null && old!.lent && old!.walletId == wallet ? old!.amount : 0;
    if (widget.lent && paise > (balance * 100).round() + back) {
      if (!await _confirm(context, 'Low balance', 'This wallet will go below zero.', 'Lend anyway')) {
        if (mounted) setState(() => saving = false);
        return;
      }
    }
    if (!mounted) return;
    final error = await context.read<PeopleProvider>().saveLoan(
        old: old,
        personId: widget.personId,
        lent: widget.lent,
        amount: paise,
        walletId: wallet!,
        description: description.text.trim(),
        date: date,
        dueDate: due,
        notes: notes.text.trim());
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => saving = false);
      _say(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.lent ? 'Money lent' : 'Money borrowed')),
        body: SafeArea(top: false, child: ListView(padding: const EdgeInsets.all(16), children: [
          AmountInput(controller: amount),
          const SizedBox(height: 12),
          _walletPicker(context, widget.lent ? 'From wallet' : 'Into wallet', wallet, (v) => setState(() => wallet = v)),
          const SizedBox(height: 12),
          _field(description, 'Description'),
          _dateTile(context, 'Date', date, (d) => setState(() => date = d), last: _today()),
          _dateTile(context, 'Expected repayment (optional)', due, (d) => setState(() => due = d),
              first: date, onClear: () => setState(() => due = null)),
          _field(notes, 'Notes (optional)'),
          PrimaryButton(label: 'Save', loading: saving, onPressed: save),
        ])),
      );
}

class RepaymentForm extends StatefulWidget {
  final Loan loan;
  final Repayment? existing;
  const RepaymentForm(this.loan, {super.key, this.existing});
  @override
  State<RepaymentForm> createState() => _RepaymentFormState();
}

class _RepaymentFormState extends State<RepaymentForm> {
  late final old = widget.existing;
  late final amount = TextEditingController(text: old == null ? '' : (old!.amount / 100).toString());
  late final note = TextEditingController(text: old?.note ?? '');
  late String? wallet = old?.walletId ?? widget.loan.walletId;
  late DateTime date = old?.date ?? _today();
  bool saving = false;

  Future<void> save() async {
    final paise = _paise(amount.text);
    final wallets = context.read<AccountProvider>();
    if (paise == null || wallet == null || wallets.byId(wallet!) == null) {
      _say(context, 'Enter an amount and wallet.');
      return;
    }
    setState(() => saving = true);
    final p = context.read<PeopleProvider>();
    final duplicate = p.repaymentsOf(widget.loan.id).any((r) => r.id != old?.id && r.amount == paise && DateUtils.isSameDay(r.date, date));
    if (duplicate && !await _confirm(context, 'Possible duplicate', 'This amount is already recorded on this date.', 'Save anyway')) {
      if (mounted) setState(() => saving = false);
      return;
    }
    final error = await p.saveRepayment(widget.loan, old: old, amount: paise, walletId: wallet!, date: date, note: note.text.trim());
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => saving = false);
      _say(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final max = context.read<PeopleProvider>().remaining(widget.loan) + (old?.amount ?? 0);
    return Scaffold(
      appBar: AppBar(title: Text(old == null ? 'Add repayment' : 'Edit repayment')),
      body: SafeArea(top: false, child: ListView(padding: const EdgeInsets.all(16), children: [
        AmountInput(controller: amount),
          const SizedBox(height: 12),
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => amount.text = (max / 100).toString(), child: Text('Full amount ${formatMoney(max / 100)}'))),
        _walletPicker(context, widget.loan.lent ? 'Received into' : 'Paid from', wallet, (v) => setState(() => wallet = v)),
        _dateTile(context, 'Date', date, (d) => setState(() => date = d), first: widget.loan.date, last: _today()),
        _field(note, 'Note (optional)'),
        PrimaryButton(label: 'Save', loading: saving, onPressed: save),
      ])),
    );
  }
}

/// Quick entry from the People app bar, laid out like Add Expense.
class AddLoanScreen extends StatefulWidget {
  const AddLoanScreen({super.key});
  @override
  State<AddLoanScreen> createState() => _AddLoanScreenState();
}

class _AddLoanScreenState extends State<AddLoanScreen> {
  final amount = TextEditingController();
  final note = TextEditingController();
  bool lent = true;
  String? personId;
  String? walletId;
  DateTime date = _today();
  bool saving = false;

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> newPerson() async {
    final people = context.read<PeopleProvider>();
    final before = people.people.map((x) => x.id).toSet();
    await _editPerson(context);
    final added = people.people.where((x) => !before.contains(x.id));
    if (mounted && added.isNotEmpty) setState(() => personId = added.first.id);
  }

  Future<void> save() async {
    final paise = _paise(amount.text);
    final wallets = context.read<AccountProvider>();
    final wallet = walletId ?? (wallets.accounts.isEmpty ? null : wallets.accounts.first.id);
    if (paise == null || personId == null || wallet == null) {
      _say(context, 'Enter an amount and select a person and wallet.');
      return;
    }
    setState(() => saving = true);
    if (lent && paise > (wallets.fallback(wallet).balance * 100).round()) {
      if (!await _confirm(context, 'Low balance', 'This wallet will go below zero.', 'Lend anyway')) {
        if (mounted) setState(() => saving = false);
        return;
      }
    }
    if (!mounted) return;
    final text = note.text.trim();
    await context.read<PeopleProvider>().saveLoan(
        personId: personId!,
        lent: lent,
        amount: paise,
        walletId: wallet,
        description: text.isEmpty ? (lent ? 'Money lent' : 'Money borrowed') : text,
        date: date,
        notes: '');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final people = context.watch<PeopleProvider>().people;
    final wallets = context.watch<AccountProvider>().accounts;
    final selectedWallet = walletId ?? (wallets.isEmpty ? null : wallets.first.id);
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 10),
          child: SectionLabel(text),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(lent ? 'Lent to' : 'Borrowed from'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(top: false, child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AmountInput(controller: amount, autofocus: true),
          const SizedBox(height: 20),
          Center(
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Lent to'), icon: Icon(Icons.arrow_upward_rounded, size: 16)),
                ButtonSegment(value: false, label: Text('Borrowed from'), icon: Icon(Icons.arrow_downward_rounded, size: 16)),
              ],
              selected: {lent},
              onSelectionChanged: (s) => setState(() => lent = s.first),
            ),
          ),
          label('Person'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final x in people.where((x) => !x.archived || x.id == personId))
              ChoiceChip(label: Text(x.name), selected: personId == x.id, onSelected: (_) => setState(() => personId = x.id)),
            ActionChip(avatar: const Icon(Icons.add, size: 16), label: const Text('New'), onPressed: newPerson),
          ]),
          label('Wallet'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in wallets)
              AccountChip(account: a, selected: selectedWallet == a.id, onTap: () => setState(() => walletId = a.id)),
          ]),
          const SizedBox(height: 12),
          _dateTile(context, 'Date', date, (d) => setState(() => date = d), last: _today()),
          label('Note (optional)'),
          TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'Add a note...')),
          const SizedBox(height: 32),
          PrimaryButton(label: 'Save', loading: saving, onPressed: save),
        ]),
      )),
    );
  }
}
