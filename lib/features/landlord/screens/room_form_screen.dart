import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';
import '../../../core/utils/validators.dart';
import '../../../core/theme/app_colors.dart';

class RoomFormScreen extends StatefulWidget {
  final RoomModel? room;
  const RoomFormScreen({super.key, this.room});

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = RoomRepository();
  bool _saving = false;

  late final TextEditingController _numberCtrl;
  late final TextEditingController _floorCtrl;
  late final TextEditingController _rentCtrl;
  late final TextEditingController _capacityCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _electricCtrl;
  late final TextEditingController _waterCtrl;

  String _type = 'Single';
  String _status = 'Available';

  static const _types = [
    'Single',
    'Double',
    'Studio',
    'Suite',
    'Shared',
    'Other'
  ];
  static const _statuses = ['Available', 'Occupied', 'Maintenance'];

  @override
  void initState() {
    super.initState();
    final r = widget.room;
    _numberCtrl = TextEditingController(text: r?.roomNumber ?? '');
    _floorCtrl = TextEditingController(text: r?.floor.toString() ?? '');
    _rentCtrl =
        TextEditingController(text: r?.monthlyRate.toStringAsFixed(2) ?? '');
    _capacityCtrl =
        TextEditingController(text: r?.capacity?.toString() ?? '1');
    _descCtrl = TextEditingController(text: r?.description ?? '');
    _electricCtrl = TextEditingController(
        text: r?.electricMeterInitial.toStringAsFixed(2) ?? '0');
    _waterCtrl = TextEditingController(
        text: r?.waterMeterInitial.toStringAsFixed(2) ?? '0');
    _type = r?.roomType ?? 'Single';
    _status = r?.status ?? 'Available';
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    _floorCtrl.dispose();
    _rentCtrl.dispose();
    _capacityCtrl.dispose();
    _descCtrl.dispose();
    _electricCtrl.dispose();
    _waterCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final auth = context.read<AuthCubit>().state as AuthAuthenticated;
      final isNew = widget.room == null;
      final room = RoomModel(
        id: widget.room?.id ?? const Uuid().v4(),
        landlordId: auth.profile.id,
        roomNumber: Validators.sanitize(_numberCtrl.text),
        floor: int.tryParse(_floorCtrl.text.trim()) ?? 0,
        roomType: _type,
        status: _status,
        monthlyRate: double.parse(_rentCtrl.text.trim()),
        capacity: int.tryParse(_capacityCtrl.text.trim()),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : Validators.sanitize(_descCtrl.text),
        electricMeterInitial: double.tryParse(_electricCtrl.text) ?? 0,
        waterMeterInitial: double.tryParse(_waterCtrl.text) ?? 0,
        amenities: widget.room?.amenities ?? [],
        photoUrls: widget.room?.photoUrls ?? [],
        createdAt: widget.room?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );
      if (isNew) {
        await _repo.createRoom(room);
      } else {
        await _repo.updateRoom(room);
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
    final isNew = widget.room == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'Add Room' : 'Edit Room'),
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
            TextFormField(
              controller: _numberCtrl,
              decoration:
                  const InputDecoration(labelText: 'Room Number *'),
              maxLength: 20,
              validator: Validators.roomNumber,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _floorCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Floor'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(labelText: 'Room Type'),
              items: _types
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: _statuses
                  .map((s) =>
                      DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _rentCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Monthly Rent (₱) *'),
              validator: Validators.positiveNumber,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _capacityCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Capacity (persons)'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Description'),
              validator: (v) => Validators.optionalText(v, maxLength: 500, fieldName: 'Description'),
            ),
            const SizedBox(height: 24),
            Text('Meter Initial Readings',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    )),
            const SizedBox(height: 12),
            TextFormField(
              controller: _electricCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Electric Initial (kWh)'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _waterCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: 'Water Initial (m³)'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
