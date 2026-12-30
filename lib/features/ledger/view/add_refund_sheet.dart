import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/money.dart';
import '../../../core/periods.dart';
import '../../auth/cubit/session_cubit.dart';
import '../cubit/ledger_cubit.dart';

Future<void> showAddRefund(BuildContext context) {
  final ledger = context.read<LedgerCubit>();
  final session = context.read<SessionCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: ledger),
        BlocProvider.value(value: session),
      ],
      child: const _AddRefundSheet(),
    ),
  );
}

class _AddRefundSheet extends StatefulWidget {
  const _AddRefundSheet();

  @override
  State<_AddRefundSheet> createState() => _AddRefundSheetState();
}

class _AddRefundSheetState extends State<_AddRefundSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _from = TextEditingController();
  late final String _id = context.read<LedgerCubit>().repo.newId();
  DateTime _date = DateTime.now();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _from.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2025, 12),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final session = context.read<SessionCubit>().state;
    if (_busy ||
        session is! SessionActive ||
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<LedgerCubit>().repo.addRefund(
        id: _id,
        amount: parsePiastres(_amount.text)!,
        from: _from.text.trim(),
        date: _date,
        byUid: session.user.uid,
        byName: session.member.name,
      );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('تم تسجيل الاسترداد')),
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر الحفظ، حاول مرة أخرى');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ledger = context.watch<LedgerCubit>().state;
    final balance = ledger is LedgerLoaded ? ledger.balance : null;
    final amount = parsePiastres(_amount.text);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('استرداد مبلغ', style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textDirection: TextDirection.ltr,
                style: theme.textTheme.headlineSmall,
                decoration: const InputDecoration(
                  labelText: 'المبلغ',
                  suffixText: 'ج.م',
                ),
                validator: (v) {
                  final p = parsePiastres(v ?? '');
                  return p == null || p <= 0 ? 'اكتب مبلغًا صحيحًا' : null;
                },
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _from,
                decoration: const InputDecoration(
                  labelText: 'مصدر الاسترداد',
                  hintText: 'مثال: محل الأدوات - مرتجع لمبات',
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'اكتب مصدر الاسترداد'
                    : null,
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text('التاريخ'),
                trailing: Text(formatDate(_date)),
                onTap: _pickDate,
              ),
              if (balance != null && amount != null && amount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'سيُضاف ${formatEgp(amount)} إلى الرصيد. الرصيد بعد الحفظ: ${formatEgp(balance + amount)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.check),
                label: const Text('حفظ الاسترداد'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
