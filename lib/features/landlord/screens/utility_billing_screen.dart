import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../features/subscription/cubit/subscription_cubit.dart';
import '../../../data/models/utility_bill_model.dart';
import '../../../data/models/utility_rate_config_model.dart';
import '../../../data/models/tenant_model.dart';
import '../../../data/repositories/utility_bill_repository.dart';
import '../../../data/repositories/tenant_repository.dart';
import '../../../data/services/storage_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/utility_calculator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/feature_gate_widget.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/loading_skeleton.dart';

class UtilityBillingScreen extends StatefulWidget {
  const UtilityBillingScreen({super.key});

  @override
  State<UtilityBillingScreen> createState() =>
      _UtilityBillingScreenState();
}

class _UtilityBillingScreenState extends State<UtilityBillingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthCubit>().state;

    return BlocProvider(
      create: (_) {
        final cubit = SubscriptionCubit();
        if (auth is AuthAuthenticated && auth.profile.role == 'landlord') {
          cubit.load(auth.profile.id);
        }
        return cubit;
      },
      child: BlocBuilder<SubscriptionCubit, SubscriptionState>(
        builder: (context, state) {
          if (state is SubscriptionInitial || state is SubscriptionLoading) {
            return Scaffold(
              appBar: AppBar(title: const Text('Utility Billing')),
              body: const FormPageSkeleton(fieldCount: 6),
            );
          }

          final hasAccess = state is SubscriptionLoaded &&
              state.subscription.hasFeature('utility_billing');

          return FeatureGateWidget(
            hasAccess: hasAccess,
            featureName: 'Utility Billing',
            requiredPlan: 'Pro',
            child: Scaffold(
              appBar: AppBar(
                title: const Text('Utility Billing'),
                bottom: TabBar(
                  controller: _tabController,
                  tabs: const [
                    Tab(text: 'Bills'),
                    Tab(text: 'Rate Config'),
                  ],
                ),
              ),
              body: TabBarView(
                controller: _tabController,
                children: const [
                  _BillsTab(),
                  _RateConfigTab(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BillsTab extends StatefulWidget {
  const _BillsTab();

  @override
  State<_BillsTab> createState() => _BillsTabState();
}

class _BillsTabState extends State<_BillsTab> {
  final _repo = UtilityBillRepository();
  List<UtilityBillModel> _bills = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final bills =
          await _repo.getLandlordBills(landlordId: auth.profile.id);
      if (mounted) setState(() => _bills = bills);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _record() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const _RecordBillDialog(),
    );
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _record,
        icon: const Icon(Icons.bolt_rounded),
        label: const Text('Record Reading'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const ListPageSkeleton()
            : _bills.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.electric_meter_outlined,
                    title: 'No bills yet',
                    action: FilledButton.icon(
                      icon: const Icon(Icons.bolt_rounded),
                      label: const Text('Record Reading'),
                      onPressed: _record,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: _bills.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 8),
                    itemBuilder: (_, i) =>
                        _BillTile(bill: _bills[i], onRefresh: _load),
                  ),
      ),
    );
  }
}

class _BillTile extends StatelessWidget {
  final UtilityBillModel bill;
  final VoidCallback onRefresh;

  const _BillTile({required this.bill, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = bill.isElectricity
        ? Icons.electric_bolt_rounded
        : Icons.water_drop_rounded;
    final color = bill.isElectricity ? Colors.orange : Colors.blue;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bill.tenantName ?? bill.tenantId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${bill.billingMonth} · Room ${bill.roomNumber ?? ''} · ${bill.consumption.toStringAsFixed(2)} ${bill.unit}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.format(bill.totalAmount),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: bill.paymentStatus == 'Paid'
                        ? AppColors.success.withValues(alpha: 0.15)
                        : AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    bill.paymentStatus ?? 'Pending',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: bill.paymentStatus == 'Paid'
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordBillDialog extends StatefulWidget {
  const _RecordBillDialog();

  @override
  State<_RecordBillDialog> createState() => _RecordBillDialogState();
}

class _RecordBillDialogState extends State<_RecordBillDialog> {
  final _formKey = GlobalKey<FormState>();
  final _repo = UtilityBillRepository();
  final _tenantRepo = TenantRepository();
  final _storageService = StorageService();
  final _picker = ImagePicker();

  List<TenantModel> _tenants = [];
  String? _selectedTenantId;
  String _utilityType = 'electricity';
  String _billingMonth = DateFormatter.toBillingMonth(DateTime.now());
  final _prevCtrl = TextEditingController();
  final _currCtrl = TextEditingController();
  String? _meterPhotoUrl;
  bool _saving = false;
  double? _preview;
  UtilityRateConfigModel? _rateConfig;

  @override
  void initState() {
    super.initState();
    _loadData();
    _prevCtrl.addListener(_updatePreview);
    _currCtrl.addListener(_updatePreview);
  }

  @override
  void dispose() {
    _prevCtrl.dispose();
    _currCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    final tenants = await _tenantRepo.getTenants(
        landlordId: auth.profile.id, activeOnly: true);
    final config = await _repo.getRateConfig(auth.profile.id);
    if (mounted) {
      setState(() {
        _tenants = tenants;
        _rateConfig = config;
      });
    }
  }

  void _updatePreview() {
    final prev = double.tryParse(_prevCtrl.text);
    final curr = double.tryParse(_currCtrl.text);
    if (prev == null || curr == null || curr <= prev) {
      setState(() => _preview = null);
      return;
    }
    if (_utilityType == 'electricity' && _rateConfig != null) {
      final dynamic result = UtilityBillCalculator.calculateElectricity(
        previousReading: prev,
        currentReading: curr,
        generationRate: _rateConfig!.elecGenerationRate,
        distributionRate: _rateConfig!.elecDistributionRate,
        taxesRate: _rateConfig!.elecTaxesRate,
        fixedCharge: _rateConfig!.elecFixedCharge,
        markupPct: _rateConfig!.elecMarkupPct,
      );
      setState(() => _preview = result.totalAmount);
    } else if (_utilityType == 'water' && _rateConfig != null) {
      final dynamic result = UtilityBillCalculator.calculateWater(
        previousReading: prev,
        currentReading: curr,
        baseRate: _rateConfig!.waterBaseRate,
        envFeeRate: _rateConfig!.waterEnvFee,
        sewerRate: _rateConfig!.waterSewerCharge,
        minimumCharge: _rateConfig!.waterMinimumCharge,
        markupPct: _rateConfig!.waterMarkupPct,
      );
      setState(() => _preview = result.totalAmount);
    }
  }

  Future<void> _pickPhoto() async {
    final file =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (file == null) return;
    if (!mounted) return;
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    final url = await _storageService.uploadMeterPhoto(
      auth.profile.id,
      '${_selectedTenantId ?? 'unknown'}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      File(file.path),
    );
    if (mounted) setState(() => _meterPhotoUrl = url);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTenantId == null) return;
    setState(() => _saving = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final prev = double.parse(_prevCtrl.text);
      final curr = double.parse(_currCtrl.text);

      if (_rateConfig == null) {
        throw Exception('Rate configuration not found');
      }

      final dynamic result = _utilityType == 'electricity'
          ? UtilityBillCalculator.calculateElectricity(
              previousReading: prev,
              currentReading: curr,
              generationRate: _rateConfig!.elecGenerationRate,
              distributionRate: _rateConfig!.elecDistributionRate,
              taxesRate: _rateConfig!.elecTaxesRate,
              fixedCharge: _rateConfig!.elecFixedCharge,
              markupPct: _rateConfig!.elecMarkupPct,
            )
          : UtilityBillCalculator.calculateWater(
              previousReading: prev,
              currentReading: curr,
              baseRate: _rateConfig!.waterBaseRate,
              envFeeRate: _rateConfig!.waterEnvFee,
              sewerRate: _rateConfig!.waterSewerCharge,
              minimumCharge: _rateConfig!.waterMinimumCharge,
              markupPct: _rateConfig!.waterMarkupPct,
            );

      await _repo.recordBill(UtilityBillModel(
        id: '',
        tenantId: _selectedTenantId!,
        landlordId: auth.profile.id,
        utilityType: _utilityType,
        billingMonth: _billingMonth,
        previousReading: prev,
        currentReading: curr,
        consumption: result is ElectricBillResult
            ? result.consumptionKwh
            : result.consumptionCubicMeters,
        readingDate: DateTime.now(),
        readingPhotoUrl: _meterPhotoUrl,
        baseAmount: result is ElectricBillResult
            ? result.generationCharge + result.distributionCharge
            : result.waterCharge,
        surcharges: result is ElectricBillResult
            ? result.taxesAndFees
            : result.environmentalFee,
        fixedCharge: result is ElectricBillResult
            ? result.fixedCharge
            : result.minimumCharge,
        markupAmount: result is ElectricBillResult
            ? result.markupAmount
            : result.markupAmount,
        totalAmount: result.totalAmount,
        rateSnapshot: {
          'generation_rate': _rateConfig!.elecGenerationRate,
          'distribution_rate': _rateConfig!.elecDistributionRate,
          'taxes_rate': _rateConfig!.elecTaxesRate,
          'fixed_charge': _rateConfig!.elecFixedCharge,
          'markup_pct': _rateConfig!.elecMarkupPct,
          'water_base_rate': _rateConfig!.waterBaseRate,
          'water_env_fee': _rateConfig!.waterEnvFee,
          'water_sewer_charge': _rateConfig!.waterSewerCharge,
          'water_minimum_charge': _rateConfig!.waterMinimumCharge,
          'water_markup_pct': _rateConfig!.waterMarkupPct,
        },
        status: 'Unpaid',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record Meter Reading'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String?>(
                  initialValue: _selectedTenantId,
                  decoration:
                      const InputDecoration(labelText: 'Tenant *'),
                  items: _tenants
                      .map((t) => DropdownMenuItem(
                          value: t.id, child: Text(t.displayName)))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _selectedTenantId = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _utilityType,
                  decoration:
                      const InputDecoration(labelText: 'Utility Type'),
                  items: const [
                    DropdownMenuItem(
                        value: 'electricity', child: Text('Electricity')),
                    DropdownMenuItem(
                        value: 'water', child: Text('Water')),
                  ],
                  onChanged: (v) {
                    setState(() => _utilityType = v!);
                    _updatePreview();
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _billingMonth,
                  decoration: const InputDecoration(
                      labelText: 'Billing Month (YYYY-MM)'),
                  onChanged: (v) => _billingMonth = v,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _prevCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Previous Reading'),
                  validator: (v) => v == null || v.isEmpty
                      ? 'Required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _currCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Current Reading'),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    final curr = double.tryParse(v);
                    final prev = double.tryParse(_prevCtrl.text);
                    if (curr != null && prev != null && curr <= prev) {
                      return 'Must be greater than previous';
                    }
                    return null;
                  },
                ),
                if (_preview != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calculate_outlined,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Estimated: ${CurrencyFormatter.format(_preview!)}',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(_meterPhotoUrl != null
                      ? 'Photo Uploaded ✓'
                      : 'Take Meter Photo'),
                  onPressed: _pickPhoto,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Record'),
        ),
      ],
    );
  }
}

class _RateConfigTab extends StatefulWidget {
  const _RateConfigTab();

  @override
  State<_RateConfigTab> createState() => _RateConfigTabState();
}

class _RateConfigTabState extends State<_RateConfigTab> {
  final _repo = UtilityBillRepository();
  final _formKey = GlobalKey<FormState>();
  bool _loading = true;
  bool _saving = false;
  UtilityRateConfigModel? _config;

  final _genCtrl = TextEditingController();
  final _distCtrl = TextEditingController();
  final _taxCtrl = TextEditingController();
  final _fixedCtrl = TextEditingController();
  final _waterCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _genCtrl.dispose();
    _distCtrl.dispose();
    _taxCtrl.dispose();
    _fixedCtrl.dispose();
    _waterCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    final config = await _repo.getRateConfig(auth.profile.id);
    if (mounted) {
      setState(() {
        _config = config;
        _loading = false;
      });
      if (config != null) {
        _genCtrl.text = config.elecGenerationRate.toStringAsFixed(4);
        _distCtrl.text = config.elecDistributionRate.toStringAsFixed(4);
        _taxCtrl.text = config.elecTaxesRate.toStringAsFixed(4);
        _fixedCtrl.text = config.elecFixedCharge.toStringAsFixed(2);
        _waterCtrl.text = config.waterBaseRate.toStringAsFixed(4);
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final config = UtilityRateConfigModel(
        id: _config?.id ?? '',
        landlordId: auth.profile.id,
        elecGenerationRate: double.parse(_genCtrl.text),
        elecDistributionRate: double.parse(_distCtrl.text),
        elecTaxesRate: double.parse(_taxCtrl.text),
        elecFixedCharge: double.parse(_fixedCtrl.text),
        elecMarkupPct: 0,
        waterUtility: 'Custom',
        waterBaseRate: double.parse(_waterCtrl.text),
        waterEnvFee: 0,
        waterSewerCharge: 0,
        waterMinimumCharge: 0,
        waterMarkupPct: 0,
        updatedAt: DateTime.now(),
      );
      await _repo.upsertRateConfig(config);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rate config saved')),
        );
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const FormPageSkeleton(fieldCount: 5);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Electricity Rates (₱/kWh)',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _genCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Generation Rate'),
              validator: Validators.positiveNumber,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _distCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Distribution Rate'),
              validator: Validators.positiveNumber,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _taxCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Taxes & Other Charges'),
              validator: Validators.positiveNumber,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _fixedCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Fixed Charge (₱)'),
              validator: Validators.positiveNumber,
            ),
            const SizedBox(height: 24),
            Text('Water Rate (₱/m³)',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _waterCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Base Rate per m³'),
              validator: Validators.positiveNumber,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator()
                    : const Text('Save Rate Config'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Validators {
  static String? positiveNumber(String? v) {
    if (v == null || v.isEmpty) return 'Required';
    final n = double.tryParse(v);
    if (n == null || n <= 0) return 'Enter a valid positive number';
    return null;
  }
}
