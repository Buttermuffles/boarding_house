import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/tenant_model.dart';
import '../../../data/models/room_model.dart';
import '../../../data/repositories/tenant_repository.dart';
import '../../../data/repositories/room_repository.dart';
import '../../../core/utils/validators.dart';
import '../../../core/theme/app_colors.dart';

class TenantFormScreen extends StatefulWidget {
  final TenantModel? tenant;
  const TenantFormScreen({super.key, this.tenant});

  @override
  State<TenantFormScreen> createState() => _TenantFormScreenState();
}

class _TenantFormScreenState extends State<TenantFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tenantRepo = TenantRepository();
  final _roomRepo = RoomRepository();
  bool _saving = false;
  List<RoomModel> _availableRooms = [];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emergencyNameCtrl;
  late final TextEditingController _emergencyPhoneCtrl;
  late final TextEditingController _rentCtrl;
  late final TextEditingController _depositCtrl;

  String? _selectedRoomId;
  DateTime? _moveInDate;

  @override
  void initState() {
    super.initState();
    final t = widget.tenant;
    _nameCtrl = TextEditingController(text: t?.profile?.fullName ?? '');
    _emailCtrl = TextEditingController(text: t?.profile?.email ?? '');
    _phoneCtrl = TextEditingController(text: t?.profile?.phone ?? '');
    _emergencyNameCtrl =
        TextEditingController(text: t?.profile?.emergencyContactName ?? '');
    _emergencyPhoneCtrl =
        TextEditingController(text: t?.profile?.emergencyContactPhone ?? '');
    _rentCtrl = TextEditingController(
        text: t?.monthlyRent?.toStringAsFixed(2) ?? '');
    _depositCtrl = TextEditingController(
        text: t?.depositAmount?.toStringAsFixed(2) ?? '0');
    _selectedRoomId = t?.roomId;
    _moveInDate = t?.moveInDate;
    _loadRooms();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    _rentCtrl.dispose();
    _depositCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRooms() async {
    final auth = context.read<AuthCubit>().state as AuthAuthenticated;
    final rooms = await _roomRepo.getRooms(
      landlordId: auth.profile.id,
      statusFilter: 'Available',
    );
    if (mounted) {
      setState(() {
        _availableRooms = rooms;
        // Include current room if editing
        if (widget.tenant?.room != null &&
            !rooms.any((r) => r.id == widget.tenant!.roomId)) {
          _availableRooms = [widget.tenant!.room!, ...rooms];
        }
      });
    }
  }

  Future<void> _pickMoveInDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveInDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _moveInDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final isNew = widget.tenant == null;

      final profile = widget.tenant?.profile?.copyWith(
            fullName: _nameCtrl.text.trim().isEmpty
                ? widget.tenant?.profile?.fullName
                : Validators.sanitize(_nameCtrl.text),
            email: _emailCtrl.text.trim().isEmpty
                ? widget.tenant?.profile?.email
                : _emailCtrl.text.trim().toLowerCase(),
            phone: _phoneCtrl.text.isEmpty ? null : _phoneCtrl.text.trim(),
            emergencyContactName: _emergencyNameCtrl.text.isEmpty
                ? null
                : Validators.sanitize(_emergencyNameCtrl.text),
            emergencyContactPhone: _emergencyPhoneCtrl.text.isEmpty
                ? null
                : _emergencyPhoneCtrl.text.trim(),
          );

      final tenant = TenantModel(
        id: widget.tenant?.id ?? const Uuid().v4(),
        userId: widget.tenant?.userId ?? auth.profile.id,
        landlordId: auth.profile.id,
        roomId: _selectedRoomId,
        moveInDate: _moveInDate ?? DateTime.now(),
        depositPaid: widget.tenant?.depositPaid ??
            (double.tryParse(_depositCtrl.text) ?? 0),
        depositReturned: widget.tenant?.depositReturned ?? 0,
        monthlyRent: _rentCtrl.text.isEmpty
            ? null
            : double.tryParse(_rentCtrl.text),
        depositAmount: double.tryParse(_depositCtrl.text),
        isActive: true,
        createdAt: widget.tenant?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        profile: profile ?? widget.tenant?.profile,
        room: widget.tenant?.room,
      );

      if (isNew) {
        await _tenantRepo.createTenant(tenant);
        // Update room to Occupied
        if (_selectedRoomId != null) {
          await _roomRepo.updateRoomStatus(_selectedRoomId!, 'Occupied');
        }
      } else {
        await _tenantRepo.updateTenant(tenant);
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
    final isNew = widget.tenant == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'Add Tenant' : 'Edit Tenant'),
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
            Text('Personal Info',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name *'),
              maxLength: 100,
              validator: Validators.required,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration:
                  const InputDecoration(labelText: 'Phone Number'),
            ),
            const SizedBox(height: 24),
            Text('Room & Rent',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              value: _selectedRoomId,
              decoration:
                  const InputDecoration(labelText: 'Assign Room'),
              items: [
                const DropdownMenuItem(value: null, child: Text('None')),
                ..._availableRooms.map((r) => DropdownMenuItem(
                      value: r.id,
                      child: Text('Room ${r.roomNumber}'),
                    )),
              ],
              onChanged: (v) => setState(() => _selectedRoomId = v),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _rentCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Monthly Rent (₱)'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _depositCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Security Deposit (₱)'),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Move-in Date'),
              subtitle: Text(_moveInDate != null
                  ? '${_moveInDate!.year}-${_moveInDate!.month.toString().padLeft(2, '0')}-${_moveInDate!.day.toString().padLeft(2, '0')}'
                  : 'Not set'),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: _pickMoveInDate,
            ),
            const SizedBox(height: 24),
            Text('Emergency Contact',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emergencyNameCtrl,
              decoration:
                  const InputDecoration(labelText: 'Contact Name'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emergencyPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration:
                  const InputDecoration(labelText: 'Contact Phone'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
