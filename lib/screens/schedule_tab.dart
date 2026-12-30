import 'package:flutter/material.dart';

import '../models/smart_home_models.dart';
import '../state/jarvis_app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/smart_switch.dart';

/// Tab 2: Jadwal Otomatis (Automation / Schedule).
/// Selaras dengan bahasa desain kartu bulat lembut + badge ikon kotak biru.
class ScheduleTab extends StatelessWidget {
  const ScheduleTab({super.key, required this.appState});

  final JarvisAppState appState;

  void _openScheduleEditor(
    BuildContext context, {
    SmartSchedule? existing,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ScheduleEditorSheet(
        appState: appState,
        existing: existing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheduleState = appState.scheduleState;
    final deviceState = appState.deviceState;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Otomatis'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconSquareTile(
              icon: Icons.add,
              size: 38,
              isActive: true,
              onTap: () => _openScheduleEditor(context),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([scheduleState, deviceState]),
        builder: (context, _) {
          final items = scheduleState.schedules;
          final countdowns = scheduleState.countdownTimers;
          final now = DateTime.now();
          return SingleChildScrollView(
            child: ResponsiveContainer(
              maxWidth: 780,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Banner ringkasan jadwal & timer aktif bergaya kartu biru solid.
                  SoftSurfaceCard(
                    isPrimary: true,
                    borderRadius: 24,
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.schedule_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                countdowns.isEmpty
                                    ? '${scheduleState.enabledCount} Jadwal Aktif'
                                    : '${scheduleState.enabledCount} Jadwal · ${countdowns.length} Timer Aktif',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Tekan "Uji Sekarang" atau mulai timer hitung mundur dari halaman detail perangkat.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (countdowns.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const SectionHeader(
                      title: 'Timer Hitung Mundur Aktif',
                      subtitle: 'Tetap berjalan meski berpindah tab',
                    ),
                    const SizedBox(height: 10),
                    for (final timer in countdowns) ...[
                      _CountdownCard(
                        timer: timer,
                        device: deviceState.deviceById(timer.deviceId),
                        now: now,
                        onCancel: () => scheduleState.cancelCountdown(timer.id),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                  const SizedBox(height: 18),

                  if (items.isEmpty)
                    SoftSurfaceCard(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 32,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Belum ada jadwal otomatis.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => _openScheduleEditor(context),
                            icon: const Icon(Icons.add),
                            label: const Text('Buat Jadwal Pertama'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final schedule in items) ...[
                      _ScheduleCard(
                        schedule: schedule,
                        targetLabel: _describeTarget(schedule),
                        onToggle: () =>
                            scheduleState.toggleSchedule(schedule.id),
                        onTest: () {
                          scheduleState.triggerNow(schedule.id);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Jadwal "${schedule.title}" berhasil diuji.',
                                ),
                              ),
                            );
                        },
                        onEdit: () =>
                            _openScheduleEditor(context, existing: schedule),
                        onDelete: () =>
                            scheduleState.deleteSchedule(schedule.id),
                      ),
                      const SizedBox(height: 14),
                    ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _describeTarget(SmartSchedule schedule) {
    if (schedule.targetType == ScheduleTargetType.scene &&
        schedule.sceneId != null) {
      final scene = appState.deviceState.sceneById(schedule.sceneId!);
      return 'Mode: ${scene?.name ?? 'Scene'}';
    }
    if (schedule.deviceId != null) {
      final device = appState.deviceState.deviceById(schedule.deviceId!);
      final action = device?.category == DeviceCategory.smartLock
          ? (schedule.targetIsOn ? 'Kunci' : 'Buka')
          : (schedule.targetIsOn ? 'Nyalakan' : 'Matikan');
      return '$action ${device?.name ?? 'Perangkat'}';
    }
    return 'Target tidak tersedia';
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({
    required this.timer,
    required this.device,
    required this.now,
    required this.onCancel,
  });

  final CountdownTimer timer;
  final SmartDevice? device;
  final DateTime now;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLock = device?.category == DeviceCategory.smartLock;
    final actionVerb = isLock
        ? (timer.targetIsOn ? 'Kunci' : 'Buka')
        : (timer.targetIsOn ? 'Nyalakan' : 'Matikan');

    return SoftSurfaceCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconSquareTile(
                icon: Icons.timer_outlined,
                size: 44,
                isActive: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timer.formattedRemaining(now),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: scheme.primary,
                      ),
                    ),
                    Text(
                      '$actionVerb ${device?.name ?? "Perangkat"}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                onPressed: onCancel,
                child: const Text('Batal'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: timer.progress(now),
              minHeight: 6,
              color: scheme.primary,
              backgroundColor: scheme.onSurface.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.schedule,
    required this.targetLabel,
    required this.onToggle,
    required this.onTest,
    required this.onEdit,
    required this.onDelete,
  });

  final SmartSchedule schedule;
  final String targetLabel;
  final VoidCallback onToggle;
  final VoidCallback onTest;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final last = schedule.lastTriggeredAt;

    return SoftSurfaceCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IconSquareTile(
                icon: schedule.targetType == ScheduleTargetType.scene
                    ? Icons.layers_outlined
                    : Icons.alarm_outlined,
                size: 50,
                isActive: schedule.isEnabled,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.formattedTime,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: schedule.isEnabled
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      schedule.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$targetLabel · ${schedule.daysSummary}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              SmartToggle(
                value: schedule.isEnabled,
                semanticsLabel: 'Aktifkan jadwal ${schedule.title}',
                onChanged: (_) => onToggle(),
              ),
            ],
          ),
          if (last != null) ...[
            const SizedBox(height: 10),
            Text(
              'Terakhir dijalankan pukul ${FormatHelper.timeWithSeconds(last)}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onTest,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Uji Sekarang'),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: onDelete,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScheduleEditorSheet extends StatefulWidget {
  const _ScheduleEditorSheet({
    required this.appState,
    this.existing,
  });

  final JarvisAppState appState;
  final SmartSchedule? existing;

  @override
  State<_ScheduleEditorSheet> createState() => _ScheduleEditorSheetState();
}

class _ScheduleEditorSheetState extends State<_ScheduleEditorSheet> {
  static const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  late final TextEditingController _titleController;
  late TimeOfDay _time;
  late Set<int> _selectedDays;
  late ScheduleTargetType _targetType;
  String? _selectedDeviceId;
  String? _selectedSceneId;
  bool _targetIsOn = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final devices = widget.appState.deviceState.devices;
    final scenes = widget.appState.deviceState.scenes;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _time = existing != null
        ? TimeOfDay(hour: existing.hour, minute: existing.minute)
        : const TimeOfDay(hour: 19, minute: 0);
    _selectedDays = existing != null
        ? {...existing.activeDays}
        : {1, 2, 3, 4, 5, 6, 7};
    _targetType = existing?.targetType ?? ScheduleTargetType.device;
    _selectedDeviceId = existing?.deviceId ??
        (devices.isNotEmpty ? devices.first.id : null);
    _selectedSceneId =
        existing?.sceneId ?? (scenes.isNotEmpty ? scenes.first.id : null);
    _targetIsOn = existing?.targetIsOn ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  void _save() {
    final existing = widget.existing;
    if (existing != null) {
      if (_titleController.text.trim().length < 3) {
        setState(() => _error = 'Nama jadwal minimal 3 karakter.');
        return;
      }
      if (_selectedDays.isEmpty) {
        setState(() => _error = 'Pilih minimal 1 hari aktif.');
        return;
      }
      widget.appState.scheduleState.updateSchedule(
        existing.copyWith(
          title: _titleController.text.trim(),
          hour: _time.hour,
          minute: _time.minute,
          activeDays: [..._selectedDays]..sort(),
          targetType: _targetType,
          deviceId: _targetType == ScheduleTargetType.device
              ? _selectedDeviceId
              : null,
          sceneId:
              _targetType == ScheduleTargetType.scene ? _selectedSceneId : null,
          targetIsOn: _targetIsOn,
        ),
      );
      Navigator.of(context).pop();
      return;
    }

    final error = widget.appState.scheduleState.addSchedule(
      title: _titleController.text,
      hour: _time.hour,
      minute: _time.minute,
      activeDays: _selectedDays.toList(),
      targetType: _targetType,
      deviceId:
          _targetType == ScheduleTargetType.device ? _selectedDeviceId : null,
      sceneId:
          _targetType == ScheduleTargetType.scene ? _selectedSceneId : null,
      targetIsOn: _targetIsOn,
    );

    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final devices = widget.appState.deviceState.devices;
    final scenes = widget.appState.deviceState.scenes;
    final formattedTime =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Buat Jadwal Baru' : 'Edit Jadwal',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Nama Jadwal',
                hintText: 'Contoh: Matikan Lampu Gudang',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickTime,
              icon: const Icon(Icons.access_time),
              label: Text('Jam Eksekusi: $formattedTime'),
            ),
            const SizedBox(height: 14),
            const Text(
              'Hari Aktif',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(7, (index) {
                final dayNumber = index + 1;
                return FilterChip(
                  label: Text(_dayLabels[index]),
                  selected: _selectedDays.contains(dayNumber),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedDays.add(dayNumber);
                      } else {
                        _selectedDays.remove(dayNumber);
                      }
                    });
                  },
                );
              }),
            ),
            const SizedBox(height: 14),
            SegmentedButton<ScheduleTargetType>(
              segments: const [
                ButtonSegment(
                  value: ScheduleTargetType.device,
                  label: Text('Perangkat'),
                ),
                ButtonSegment(
                  value: ScheduleTargetType.scene,
                  label: Text('Mode (Scene)'),
                ),
              ],
              selected: {_targetType},
              onSelectionChanged: (values) =>
                  setState(() => _targetType = values.first),
            ),
            const SizedBox(height: 12),
            if (_targetType == ScheduleTargetType.device) ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedDeviceId,
                decoration: const InputDecoration(labelText: 'Pilih Perangkat'),
                items: devices
                    .map(
                      (d) => DropdownMenuItem(value: d.id, child: Text(d.name)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _selectedDeviceId = value),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aksi saat jadwal berjalan'),
                subtitle: Text(_targetIsOn ? 'Nyalakan / Kunci' : 'Matikan / Buka'),
                value: _targetIsOn,
                onChanged: (value) => setState(() => _targetIsOn = value),
              ),
            ] else ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedSceneId,
                decoration: const InputDecoration(labelText: 'Pilih Mode'),
                items: scenes
                    .map(
                      (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _selectedSceneId = value),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              StatusBanner(
                icon: Icons.error_outline,
                title: 'Periksa kembali jadwal',
                message: _error!,
                color: AppColors.danger,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: const Text('Simpan Jadwal'),
            ),
          ],
        ),
      ),
    );
  }
}
