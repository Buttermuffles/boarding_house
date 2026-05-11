import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/tenant_model.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../data/repositories/tenant_repository.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/theme/app_colors.dart';

class PaymentFormScreen extends StatefulWidget {
  final PaymentModel? payment;
  const PaymentFormScreen({super.key, this.payment});

  @override
  State<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends State<PaymentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _paymentRepo = PaymentRepository();
  final _tenantRepo = TenantRepository();
  bool _saving = false;
  List<TenantModel> _tenants = [];

  late final TextEditingController _amountCtrl;
  late final TextEditingController _amountPaidCtrl;
  late final TextEditingController _referenceCtrl;
  late final TextEditingController _notesCtrl;

  String? _selectedTenantId;
  String _paymentType = 'rent';
  String _status = 'Pending';
  String _paymentMethod = 'Cash';
  String _billingMonth =
      DateFormatter.toBillingMonth(DateTime.now());
  DateTime _dueDate = DateTime.now();

  static const _paymentTypes = [
    'rent',
    'electricity',
    'water',
    'combined',
    'deposit',
    'other'
  ];
  static const _methods = [
    'Cash',
    'GCash',
    'Maya',
    'Bank Transfer',
    'Check',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.payment;
    _amountCtrl = TextEditingController(
        text: p?.amount.toStringAsFixed(2) ?? '');
    _amountPaidCtrl = TextEditingController(
        text: p?.amountPaid.toStringAsFixed(2) ?? '');
    _referenceCtrl = TextEditingController(text: p?.referenceNo ?? '');
    _notesCtrl = TextEditingController(text: p?.notes ?? '');
    _selectedTenantId = p?.tenantId;
    _paymentType = p?.paymentType ?? 'rent';
    _status = p?.status ?? 'Pending';
    _billingMonth = p?.billingMonth ??
        DateFormatter.toBillingMonth(DateTime.now());
    _dueDate = p?.dueDate ?? DateTime.now();
    _loadTenants();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _amountPaidCtrl.dispose();
    _referenceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTenants() async {
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    final tenants =
        await _tenantRepo.getTenants(landlordId: auth.profile.id);
    if (mounted) setState(() => _tenants = tenants);
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTenantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a tenant')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final isNew = widget.payment == null;
      final amountPaid = double.tryParse(_amountPaidCtrl.text) ?? 0;
      final amount = double.parse(_amountCtrl.text);

      final payment = PaymentModel(
        id: widget.payment?.id ?? const Uuid().v4(),
        tenantId: _selectedTenantId!,
        landlordId: auth.profile.id,
        paymentType: _paymentType,
        amount: amount,
        amountPaid: amountPaid,
        billingMonth: _billingMonth,
        dueDate: _dueDate,
        paidDate: amountPaid > 0 ? DateTime.now() : widget.payment?.paidDate,
        rentAmount: 0,
        electricAmount: 0,
        waterAmount: 0,
        status: amountPaid >= amount
            ? 'Paid'
            : _status,
        paymentMethod: _paymentMethod,
        referenceNo: _referenceCtrl.text.isEmpty
            ? null
            : _referenceCtrl.text.trim(),
        notes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text.trim(),
        createdAt: widget.payment?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (isNew) {
        await _paymentRepo.createPayment(payment);
      } else {
        await _paymentRepo.updatePayment(payment);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.toString()),
              backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.payment == null ? 'Record Payment' : 'Edit Payment'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String?>(
              value: _selectedTenantId,
              decoration: const InputDecoration(labelText: 'Tenant *'),
              items: _tenants
                  .map((t) => DropdownMenuItem(
                      value: t.id, child: Text(t.displayName)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedTenantId = v),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _paymentType,
              decoration:
                  const InputDecoration(labelText: 'Payment Type'),
              items: _paymentTypes
                  .map((t) =>
                      DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _paymentType = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Amount (₱) *'),
              validator: Validators.positiveNumber,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountPaidCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Amount Paid (₱)'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _billingMonth,
              decoration:
                  const InputDecoration(labelText: 'Billing Month (YYYY-MM)'),
              onChanged: (v) => _billingMonth = v,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Due Date'),
              subtitle:
                  Text(DateFormatter.toLong(_dueDate)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: _pickDueDate,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _paymentMethod,
              decoration:
                  const InputDecoration(labelText: 'Payment Method'),
              items: _methods
                  .map((m) =>
                      DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => _paymentMethod = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _referenceCtrl,
              decoration:
                  const InputDecoration(labelText: 'Reference No.'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
