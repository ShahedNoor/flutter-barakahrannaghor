import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/chef_account.dart';
import '../../domain/entities/meal_order.dart';
import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/utils/bangla_format.dart';
import '../../domain/utils/default_weekly_menu.dart';
import '../bloc/rannaghor_cubit.dart';
import 'developer_credit_footer.dart';

void _toast(BuildContext context, String msg, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        backgroundColor:
            isError ? const Color(0xFFB91C1C) : const Color(0xFF117A37),
        content: Text(msg),
      ),
    );
}

/// Safe deletion popup requiring the admin to type "delete" and tap OK.
Future<bool> _showTypeDeleteConfirmDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
}) async {
  final ctrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) {
      final colors = Theme.of(dialogCtx).colorScheme;
      final textTheme = Theme.of(dialogCtx).textTheme;
      return StatefulBuilder(
        builder: (ctx, setLocal) {
          final isMatch = ctrl.text.trim().toLowerCase() == 'delete';
          return AlertDialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
            title: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFB91C1C),
                  size: 26,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'মুছে ফেলার জন্য নিচে "delete" লিখুন এবং ওকে চাপুন:',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (_) => setLocal(() {}),
                    decoration: const InputDecoration(
                      hintText: 'delete',
                    ),
                  ),
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(false),
                      child: const Text('বাতিল'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isMatch
                          ? () => Navigator.of(dialogCtx).pop(true)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB91C1C),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('ওকে'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
  ctrl.dispose();
  return result ?? false;
}

// ════════════════════════════════════════════════════════════════════════════
// TAB 4: CHEFS & STAFF (Add Chef + Toggle Active + Reset Password)
// ════════════════════════════════════════════════════════════════════════════

class AdminChefsTab extends StatefulWidget {
  const AdminChefsTab({super.key, required this.state});
  final RannaghorState state;

  @override
  State<AdminChefsTab> createState() => _AdminChefsTabState();
}

class _AdminChefsTabState extends State<AdminChefsTab> {
  final _scrollCtrl = ScrollController();
  ChefAccount? _editing;
  final _idCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _specialtyCtrl = TextEditingController();
  final _passCtrl = TextEditingController(text: 'chef123');
  ChefShift _shift = ChefShift.fullDay;
  bool _active = true;
  bool _showPass = false;
  bool _saving = false;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _idCtrl.dispose();
    _nameCtrl.dispose();
    _specialtyCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _resetForm() {
    setState(() {
      _editing = null;
      _idCtrl.clear();
      _nameCtrl.clear();
      _specialtyCtrl.clear();
      _passCtrl.text = 'chef123';
      _shift = ChefShift.fullDay;
      _active = true;
      _showPass = false;
    });
  }

  void _startEdit(ChefAccount chef) {
    setState(() {
      _editing = chef;
      _idCtrl.text = chef.staffId;
      _nameCtrl.text = chef.name;
      _shift = chef.shift;
      _specialtyCtrl.text = chef.specialty;
      _active = chef.active;
      _passCtrl.clear();
      _showPass = false;
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _submitChef() async {
    if (_idCtrl.text.trim().isEmpty || _nameCtrl.text.trim().isEmpty) {
      _toast(context, 'স্টাফ আইডি ও শেফের নাম লিখুন।', isError: true);
      return;
    }
    setState(() => _saving = true);
    String? err;
    if (_editing != null) {
      err = await context.read<RannaghorCubit>().updateChef(
            current: _editing!,
            staffId: _idCtrl.text,
            name: _nameCtrl.text,
            shift: _shift,
            specialty: _specialtyCtrl.text,
            active: _active,
            newPassword: _passCtrl.text.trim().isEmpty ? null : _passCtrl.text,
          );
    } else {
      err = await context.read<RannaghorCubit>().addChef(
            staffId: _idCtrl.text,
            name: _nameCtrl.text,
            shift: _shift,
            specialty: _specialtyCtrl.text,
            password: _passCtrl.text,
          );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      _toast(context, err, isError: true);
      return;
    }
    final wasEdit = _editing != null;
    _resetForm();
    _toast(
      context,
      wasEdit
          ? 'শেফ / স্টাফের তথ্য সফলভাবে আপডেট হয়েছে।'
          : 'নতুন শেফ সফলভাবে যোগ করা হয়েছে।',
    );
  }

  Future<void> _showResetChefPassDialog(
    BuildContext context, {
    required String uid,
    required String label,
  }) async {
    final ctrl = TextEditingController();
    var show = false;
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
          title: Text('$label — পাসওয়ার্ড পরিবর্তন'),
          content: SizedBox(
            width: double.maxFinite,
            child: TextField(
              controller: ctrl,
              obscureText: !show,
              decoration: InputDecoration(
                labelText: 'নতুন পাসওয়ার্ড (অন্তত ৪ অক্ষর)',
                suffixIcon: IconButton(
                  onPressed: () => setLocal(() => show = !show),
                  icon: Icon(
                    show
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('বাতিল'),
            ),
            ElevatedButton(
              onPressed: () async {
                final err = await context
                    .read<RannaghorCubit>()
                    .resetUserPassword(targetUid: uid, newPassword: ctrl.text);
                if (!dialogCtx.mounted) return;
                Navigator.of(dialogCtx).pop();
                if (!context.mounted) return;
                _toast(
                  context,
                  err ?? '$label-এর পাসওয়ার্ড পরিবর্তন হয়েছে।',
                  isError: err != null,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF117A37),
                foregroundColor: Colors.white,
              ),
              child: const Text('সংরক্ষণ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _editing != null ? colors.primary : colors.outlineVariant,
              width: _editing != null ? 2 : 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _editing != null
                          ? 'শেফ / স্টাফ তথ্য পরিবর্তন (${_editing!.staffId})'
                          : 'নতুন শেফ যোগ করুন',
                      style: textTheme.titleLarge,
                    ),
                  ),
                  if (_editing != null)
                    TextButton(
                      onPressed: _resetForm,
                      child: const Text('বাতিল'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _idCtrl,
                decoration: const InputDecoration(
                  labelText: 'স্টাফ আইডি * (যেমন: CHEF02)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'শেফের নাম *'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ChefShift>(
                      key: ValueKey(
                          'chef-shift-${_editing?.id ?? 'new'}-${_shift.name}'),
                      initialValue: _shift,
                      decoration: const InputDecoration(labelText: 'শিফট'),
                      items: [
                        for (final s in ChefShift.values)
                          DropdownMenuItem(
                            value: s,
                            child: Text(s.banglaLabel),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _shift = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      decoration: InputDecoration(
                        labelText: _editing != null
                            ? 'নতুন পাসওয়ার্ড (ঐচ্ছিক)'
                            : 'পাসওয়ার্ড *',
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _showPass = !_showPass),
                          icon: Icon(
                            _showPass
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_editing != null) ...[
                const SizedBox(height: 4),
                Text(
                  'নতুন পাসওয়ার্ড সেট করতে লিখুন (অন্তত ৪ অক্ষর), না হলে ফাঁকা রাখুন।',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    dense: true,
                    title: Text(
                      _active ? 'দায়িত্বে আছেন (সক্রিয়)' : 'ছুটিতে / স্থগিত',
                      style: textTheme.titleSmall,
                    ),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _specialtyCtrl,
                decoration: const InputDecoration(
                  labelText: 'বিশেষ দক্ষতা (যেমন: মাছ ও পোলাও)',
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _saving ? null : _submitChef,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _editing != null
                      ? const Color(0xFF117A37)
                      : colors.primary,
                  foregroundColor: Colors.white,
                ),
                icon: Icon(
                  _editing != null ? Icons.check_rounded : Icons.add_rounded,
                ),
                label: Text(
                  _saving
                      ? 'সংরক্ষণ হচ্ছে...'
                      : (_editing != null
                          ? 'তথ্য আপডেট করুন'
                          : 'শেফ যোগ করুন'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'নিবন্ধিত শেফ তালিকা (${toBanglaDigits(widget.state.chefs.length)} জন)',
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        for (final chef in widget.state.chefs) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _editing?.id == chef.id
                    ? colors.primary
                    : colors.outlineVariant,
                width: _editing?.id == chef.id ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            chef.staffId,
                            style: textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                          Text(chef.name, style: textTheme.titleMedium),
                          Text(
                            '${chef.shift.banglaLabel} · ${chef.specialty}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ActionChip(
                      backgroundColor: chef.active
                          ? const Color(0xFFE6F4EE)
                          : const Color(0xFFFEE2E2),
                      label: Text(
                        chef.active ? 'দায়িত্বে আছেন' : 'ছুটিতে',
                        style: TextStyle(
                          color: chef.active
                              ? const Color(0xFF117A37)
                              : const Color(0xFFB91C1C),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () =>
                          context.read<RannaghorCubit>().toggleChefActive(chef),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _startEdit(chef),
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text('এডিট'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _showResetChefPassDialog(
                        context,
                        uid: chef.id,
                        label: '${chef.name} (${chef.staffId})',
                      ),
                      icon: const Icon(Icons.lock_reset_rounded, size: 17),
                      label: const Text('পাসওয়ার্ড'),
                    ),
                    IconButton(
                      onPressed: () async {
                        final confirmed = await _showTypeDeleteConfirmDialog(
                          context,
                          title: 'শেফ / স্টাফ মুছে ফেলবেন?',
                          subtitle:
                              '${chef.staffId} — ${chef.name} স্থায়ীভাবে তালিকা থেকে মুছে যাবে।',
                        );
                        if (!confirmed || !context.mounted) return;
                        if (_editing?.id == chef.id) _resetForm();
                        final err = await context
                            .read<RannaghorCubit>()
                            .deleteChef(chef);
                        if (context.mounted) {
                          _toast(
                            context,
                            err ??
                                '${chef.name} (${chef.staffId}) মুছে ফেলা হয়েছে।',
                            isError: err != null,
                          );
                        }
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFB91C1C),
                      ),
                      tooltip: 'মুছুন',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// TAB 5: CUTOFF TIMES
// ════════════════════════════════════════════════════════════════════════════

class AdminCutoffsTab extends StatefulWidget {
  const AdminCutoffsTab({super.key, required this.state});
  final RannaghorState state;

  @override
  State<AdminCutoffsTab> createState() => _AdminCutoffsTabState();
}

class _AdminCutoffsTabState extends State<AdminCutoffsTab> {
  CutoffSettings? _draft;
  bool _saving = false;

  CutoffSettings get _current => _draft ?? widget.state.cutoffs;

  Future<void> _pickTime(MealType meal) async {
    final (h, m) = _current.forMeal(meal);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: h, minute: m),
    );
    if (picked == null) return;
    setState(() {
      _draft = switch (meal) {
        MealType.breakfast => _current.copyWith(
            breakfastHour: picked.hour,
            breakfastMinute: picked.minute,
          ),
        MealType.lunch => _current.copyWith(
            lunchHour: picked.hour,
            lunchMinute: picked.minute,
          ),
        MealType.dinner => _current.copyWith(
            dinnerHour: picked.hour,
            dinnerMinute: picked.minute,
          ),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.outlineVariant, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('দৈনিক অর্ডারের শেষ সময় নির্ধারণ',
                  style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'প্রতিটি বেলার সময় ট্যাপ করে পরিবর্তন করুন, তারপর সংরক্ষণ করুন।',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              for (final meal in MealType.order) ...[
                Builder(
                  builder: (context) {
                    final (h, m) = _current.forMeal(meal);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: colors.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: Icon(
                            switch (meal) {
                              MealType.breakfast => Icons.wb_twilight_rounded,
                              MealType.lunch => Icons.wb_sunny_rounded,
                              MealType.dinner => Icons.nights_stay_rounded,
                            },
                            color: colors.primary,
                          ),
                          title: Text(meal.fullBangla),
                          subtitle: Text(
                            'শেষ সময়: ${formatBanglaTime(h, m)}',
                            style: textTheme.titleSmall?.copyWith(
                              color: colors.secondary,
                            ),
                          ),
                          trailing: const Icon(Icons.edit_calendar_rounded),
                          onTap: () => _pickTime(meal),
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _saving
                    ? null
                    : () async {
                        setState(() => _saving = true);
                        final err = await context
                            .read<RannaghorCubit>()
                            .saveCutoffs(_current);
                        if (!context.mounted) return;
                        setState(() {
                          _saving = false;
                          if (err == null) _draft = null;
                        });
                        _toast(
                          context,
                          err ?? 'অর্ডার সময়সীমা সংরক্ষিত হয়েছে।',
                          isError: err != null,
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF117A37),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.check_rounded),
                label: Text(_saving ? 'সংরক্ষণ হচ্ছে...' : 'সময়সীমা সংরক্ষণ করুন'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// TAB 6: MEMBERS & SEATS (Add / Edit + Floor + Room Type + Optional Reset Pass)
// ════════════════════════════════════════════════════════════════════════════

class AdminMembersTab extends StatefulWidget {
  const AdminMembersTab({super.key, required this.state});
  final RannaghorState state;

  @override
  State<AdminMembersTab> createState() => _AdminMembersTabState();
}

class _AdminMembersTabState extends State<AdminMembersTab> {
  final _scrollCtrl = ScrollController();
  MemberAccount? _editing;
  final _seatCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _nidCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _rentCtrl = TextEditingController(text: '$defaultRoomRent');
  final _passCtrl = TextEditingController(text: '1234');
  String _floor = floorOptions.first;
  String _roomType = roomTypeOptions.first;
  bool _showPass = false;
  bool _saving = false;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _seatCtrl.dispose();
    _nameCtrl.dispose();
    _nidCtrl.dispose();
    _phoneCtrl.dispose();
    _rentCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _resetForm() {
    setState(() {
      _editing = null;
      _seatCtrl.clear();
      _nameCtrl.clear();
      _nidCtrl.clear();
      _phoneCtrl.clear();
      _rentCtrl.text = '$defaultRoomRent';
      _passCtrl.text = '1234';
      _floor = floorOptions.first;
      _roomType = roomTypeOptions.first;
      _showPass = false;
    });
  }

  void _startEdit(MemberAccount m) {
    setState(() {
      _editing = m;
      _seatCtrl.text = m.seatNumber;
      _nameCtrl.text = m.name;
      _nidCtrl.text = m.nidNumber == '—' ? '' : m.nidNumber;
      _phoneCtrl.text = m.phone == '—' ? '' : m.phone;
      _rentCtrl.text = '${m.roomRent}';
      _floor = floorOptions.contains(m.floor) ? m.floor : floorOptions.first;
      _roomType = roomTypeOptions.contains(m.roomType)
          ? m.roomType
          : roomTypeOptions.first;
      _passCtrl.clear();
      _showPass = false;
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _submit() async {
    final nid = normalizeDigits(_nidCtrl.text).replaceAll(RegExp(r'\s+'), '');
    if (_seatCtrl.text.trim().isEmpty || _nameCtrl.text.trim().isEmpty) {
      _toast(context, 'সিট নম্বর ও পূর্ণ নাম লিখুন।', isError: true);
      return;
    }
    if (nid.length < 10) {
      _toast(context, 'সঠিক এনআইডি নম্বর দিন (কমপক্ষে ১০ সংখ্যা)।', isError: true);
      return;
    }
    final rent =
        int.tryParse(normalizeDigits(_rentCtrl.text).trim()) ?? defaultRoomRent;

    setState(() => _saving = true);
    String? err;
    if (_editing != null) {
      err = await context.read<RannaghorCubit>().updateMember(
            current: _editing!,
            seatNumber: _seatCtrl.text,
            name: _nameCtrl.text,
            floor: _floor,
            roomType: _roomType,
            phone: _phoneCtrl.text,
            nidNumber: nid,
            roomRent: rent,
            newPassword: _passCtrl.text.trim().isEmpty ? null : _passCtrl.text,
          );
    } else {
      err = await context.read<RannaghorCubit>().addMember(
            seatNumber: _seatCtrl.text,
            name: _nameCtrl.text,
            floor: _floor,
            roomType: _roomType,
            phone: _phoneCtrl.text,
            nidNumber: nid,
            roomRent: rent,
            password: _passCtrl.text,
          );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      _toast(context, err, isError: true);
      return;
    }
    final wasEdit = _editing != null;
    _resetForm();
    _toast(
      context,
      wasEdit ? 'সদস্যের তথ্য আপডেট হয়েছে।' : 'নতুন সদস্য যোগ করা হয়েছে।',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _editing != null ? colors.primary : colors.outlineVariant,
              width: _editing != null ? 2 : 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _editing != null
                          ? 'সদস্য তথ্য পরিবর্তন (সিট ${toBanglaDigits(_editing!.seatNumber)})'
                          : 'নতুন সদস্য / সিট যোগ করুন',
                      style: textTheme.titleLarge,
                    ),
                  ),
                  if (_editing != null)
                    TextButton(
                      onPressed: _resetForm,
                      child: const Text('বাতিল'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _seatCtrl,
                      decoration: const InputDecoration(labelText: 'সিট নম্বর *'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      decoration: InputDecoration(
                        labelText: _editing != null
                            ? 'নতুন পাসওয়ার্ড (ঐচ্ছিক)'
                            : 'পাসওয়ার্ড *',
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _showPass = !_showPass),
                          icon: Icon(
                            _showPass
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_editing != null) ...[
                const SizedBox(height: 4),
                Text(
                  'নতুন পাসওয়ার্ড সেট করতে লিখুন (অন্তত ৪ অক্ষর), না হলে ফাঁকা রাখুন।',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'পূর্ণ নাম *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nidCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'জাতীয় পরিচয়পত্র (এনআইডি) নম্বর *',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(
                          'member-floor-${_editing?.id ?? 'new'}-$_floor'),
                      initialValue: _floor,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'তলা *'),
                      items: [
                        for (final f in floorOptions)
                          DropdownMenuItem(value: f, child: Text(f)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _floor = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(
                          'member-room-${_editing?.id ?? 'new'}-$_roomType'),
                      initialValue: _roomType,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'রুমের ধরন *'),
                      items: [
                        for (final r in roomTypeOptions)
                          DropdownMenuItem(value: r, child: Text(r)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _roomType = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration:
                          const InputDecoration(labelText: 'মোবাইল নম্বর'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _rentCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'মাসিক ভাড়া (টাকা)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _editing != null
                      ? const Color(0xFF117A37)
                      : colors.primary,
                  foregroundColor: Colors.white,
                ),
                icon: Icon(
                  _editing != null ? Icons.check_rounded : Icons.add_rounded,
                ),
                label: Text(
                  _saving
                      ? 'সংরক্ষণ হচ্ছে...'
                      : (_editing != null
                          ? 'তথ্য আপডেট করুন'
                          : 'সদস্য যোগ করুন'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'নিবন্ধিত সদস্য তালিকা (${toBanglaDigits(widget.state.members.length)} জন)',
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        for (final m in widget.state.members)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _editing?.id == m.id
                    ? colors.primary
                    : colors.outlineVariant,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1917),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'সিট ${toBanglaDigits(m.seatNumber)}',
                        style: textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.name, style: textTheme.titleMedium),
                          Text(
                            '${m.floor} · ${m.roomType} · ভাড়া ${toBanglaDigits(m.roomRent)} টাকা',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ActionChip(
                      backgroundColor: m.active
                          ? const Color(0xFFE6F4EE)
                          : const Color(0xFFFEE2E2),
                      label: Text(
                        m.active ? 'সক্রিয়' : 'স্থগিত',
                        style: TextStyle(
                          color: m.active
                              ? const Color(0xFF117A37)
                              : const Color(0xFFB91C1C),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () => context
                          .read<RannaghorCubit>()
                          .toggleMemberActive(m),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'এনআইডি: ${toBanglaDigits(m.nidNumber)}  |  মোবাইল: ${m.phone}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _startEdit(m),
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text('এডিট / পাসওয়ার্ড'),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () async {
                        final confirmed = await _showTypeDeleteConfirmDialog(
                          context,
                          title: 'সদস্য মুছে ফেলবেন?',
                          subtitle:
                              'সিট ${toBanglaDigits(m.seatNumber)} — ${m.name} স্থায়ীভাবে তালিকা থেকে মুছে যাবে।',
                        );
                        if (!confirmed || !context.mounted) return;
                        if (_editing?.id == m.id) _resetForm();
                        await context.read<RannaghorCubit>().deleteMember(m);
                        if (context.mounted) {
                          _toast(
                            context,
                            'সিট ${toBanglaDigits(m.seatNumber)} মুছে ফেলা হয়েছে।',
                          );
                        }
                      },
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Color(0xFFB91C1C)),
                      tooltip: 'মুছুন',
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// TAB 7: OTHER BILLS (Per-User Custom Named Bills + Individual Room Rent)
// ════════════════════════════════════════════════════════════════════════════

class AdminOtherBillsTab extends StatefulWidget {
  const AdminOtherBillsTab({super.key, required this.state});
  final RannaghorState state;

  @override
  State<AdminOtherBillsTab> createState() => _AdminOtherBillsTabState();
}

class _AdminOtherBillsTabState extends State<AdminOtherBillsTab> {
  String? _selectedMemberId;
  final _billNameCtrl = TextEditingController();
  final _billAmountCtrl = TextEditingController();
  bool _recurring = false;

  @override
  void dispose() {
    _billNameCtrl.dispose();
    _billAmountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final members = widget.state.members;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = widget.state.now;
    final currentYM = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    if (members.isEmpty) {
      return const Center(child: Text('আগে সদস্য যোগ করুন।'));
    }

    final selected = members.firstWhere(
      (m) => m.id == _selectedMemberId,
      orElse: () => members.first,
    );

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.outlineVariant, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('নতুন কাস্টম বিল যোগ করুন', style: textTheme.titleLarge),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selected.id,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'সদস্য নির্বাচন *'),
                items: [
                  for (final m in members)
                    DropdownMenuItem(
                      value: m.id,
                      child: Text(
                        'সিট ${toBanglaDigits(m.seatNumber)} — ${m.name}',
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _selectedMemberId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _billNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'বিলের নাম * (যেমন: নতুন বেড, ওয়াই-ফাই)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _billAmountCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'টাকার পরিমাণ *'),
              ),
              const SizedBox(height: 6),
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('প্রতি মাসে যুক্ত হবে (নিয়মিত)'),
                  subtitle: Text(
                    _recurring
                        ? 'প্রতি মাসের বিলে যুক্ত হবে'
                        : 'শুধু ${formatBanglaMonthYear(currentYM)} মাসের জন্য',
                  ),
                  value: _recurring,
                  onChanged: (v) => setState(() => _recurring = v),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () async {
                  final amt = int.tryParse(
                          normalizeDigits(_billAmountCtrl.text).trim()) ??
                      0;
                  if (_billNameCtrl.text.trim().isEmpty || amt <= 0) {
                    _toast(context, 'বিলের নাম ও সঠিক টাকা লিখুন।',
                        isError: true);
                    return;
                  }
                  final err = await context.read<RannaghorCubit>().addCustomBill(
                        member: selected,
                        name: _billNameCtrl.text,
                        amount: amt,
                        month: _recurring ? 'recurring' : currentYM,
                      );
                  if (!context.mounted) return;
                  if (err == null) {
                    _billNameCtrl.clear();
                    _billAmountCtrl.clear();
                  }
                  _toast(
                    context,
                    err ?? 'কাস্টম বিল সফলভাবে যোগ হয়েছে।',
                    isError: err != null,
                  );
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('কাস্টম বিল যোগ করুন'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('সদস্যদের ভাড়া ও অন্যান্য বিল', style: textTheme.titleLarge),
        const SizedBox(height: 10),
        for (final m in members)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'সিট ${toBanglaDigits(m.seatNumber)} · ${m.name}',
                        style: textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _editRentDialog(context, m),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: Text('ভাড়া: ${toBanglaDigits(m.roomRent)} ৳'),
                    ),
                  ],
                ),
                if (m.customBills.isEmpty)
                  Text(
                    'কোনো অতিরিক্ত কাস্টম বিল নেই',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  )
                else
                  for (final cb in m.customBills)
                    Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(cb.name),
                        subtitle: Text(
                          cb.month == 'recurring'
                              ? 'প্রতি মাসে'
                              : formatBanglaMonthYear(cb.month),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${toBanglaDigits(cb.amount)} টাকা',
                              style: textTheme.titleSmall?.copyWith(
                                color: colors.primary,
                              ),
                            ),
                            IconButton(
                              onPressed: () => context
                                  .read<RannaghorCubit>()
                                  .removeCustomBill(member: m, billId: cb.id),
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 20, color: Color(0xFFB91C1C)),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _editRentDialog(BuildContext context, MemberAccount m) async {
    final ctrl = TextEditingController(text: '${m.roomRent}');
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        title: Text('${m.name} — মাসিক ভাড়া'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'নতুন ভাড়া (টাকা)'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () async {
              final nextRent =
                  int.tryParse(normalizeDigits(ctrl.text).trim()) ?? m.roomRent;
              await context.read<RannaghorCubit>().updateMemberRoomRent(
                    memberId: m.id,
                    roomRent: nextRent,
                  );
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF117A37),
              foregroundColor: Colors.white,
            ),
            child: const Text('সংরক্ষণ'),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// TAB 9: ADMIN PROFILE (Change Login ID, Name, and Password)
// ════════════════════════════════════════════════════════════════════════════

class AdminProfileTab extends StatefulWidget {
  const AdminProfileTab({super.key, required this.state});
  final RannaghorState state;

  @override
  State<AdminProfileTab> createState() => _AdminProfileTabState();
}

class _AdminProfileTabState extends State<AdminProfileTab> {
  late final TextEditingController _idCtrl;
  late final TextEditingController _nameCtrl;
  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _showCur = false;
  bool _showNew = false;
  bool _showConfirm = false;
  bool _savingProfile = false;
  bool _savingPass = false;

  @override
  void initState() {
    super.initState();
    _idCtrl = TextEditingController(
      text: widget.state.session?.identifier ?? 'ADMIN01',
    );
    _nameCtrl = TextEditingController(
      text: widget.state.session?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _nameCtrl.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Card 1: Change Admin ID & Name
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.outlineVariant, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('অ্যাডমিন আইডি ও নাম পরিবর্তন', style: textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: _idCtrl,
                decoration: const InputDecoration(
                  labelText: 'অ্যাডমিন লগইন আইডি * (যেমন: ADMIN01)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameCtrl,
                decoration:
                    const InputDecoration(labelText: 'অ্যাডমিনের পূর্ণ নাম *'),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _savingProfile
                    ? null
                    : () async {
                        setState(() => _savingProfile = true);
                        final err = await context
                            .read<RannaghorCubit>()
                            .updateAdminProfile(
                              name: _nameCtrl.text,
                              staffId: _idCtrl.text,
                            );
                        if (!context.mounted) return;
                        setState(() => _savingProfile = false);
                        _toast(
                          context,
                          err ?? 'অ্যাডমিনের আইডি ও নাম আপডেট হয়েছে।',
                          isError: err != null,
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF117A37),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  _savingProfile ? 'সংরক্ষণ হচ্ছে...' : 'তথ্য সংরক্ষণ করুন',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Card 2: Change Admin Password
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.outlineVariant, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('পাসওয়ার্ড পরিবর্তন', style: textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: _curPassCtrl,
                obscureText: !_showCur,
                decoration: InputDecoration(
                  labelText: 'বর্তমান পাসওয়ার্ড *',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _showCur = !_showCur),
                    icon: Icon(
                      _showCur
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _newPassCtrl,
                obscureText: !_showNew,
                decoration: InputDecoration(
                  labelText: 'নতুন পাসওয়ার্ড * (অন্তত ৬ অক্ষর)',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _showNew = !_showNew),
                    icon: Icon(
                      _showNew
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _confirmPassCtrl,
                obscureText: !_showConfirm,
                decoration: InputDecoration(
                  labelText: 'নতুন পাসওয়ার্ড পুনরায় লিখুন *',
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _showConfirm = !_showConfirm),
                    icon: Icon(
                      _showConfirm
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _savingPass
                    ? null
                    : () async {
                        if (_newPassCtrl.text.trim() !=
                            _confirmPassCtrl.text.trim()) {
                          _toast(
                            context,
                            'নতুন পাসওয়ার্ড এবং নিশ্চিতকরণ মেলেনি।',
                            isError: true,
                          );
                          return;
                        }
                        setState(() => _savingPass = true);
                        final err = await context
                            .read<RannaghorCubit>()
                            .changeMyPassword(
                              currentPassword: _curPassCtrl.text,
                              newPassword: _newPassCtrl.text,
                            );
                        if (!context.mounted) return;
                        setState(() => _savingPass = false);
                        if (err == null) {
                          _curPassCtrl.clear();
                          _newPassCtrl.clear();
                          _confirmPassCtrl.clear();
                        }
                        _toast(
                          context,
                          err ?? 'অ্যাডমিন পাসওয়ার্ড পরিবর্তন হয়েছে।',
                          isError: err != null,
                        );
                      },
                icon: const Icon(Icons.lock_rounded),
                label: Text(
                  _savingPass ? 'পরিবর্তন হচ্ছে...' : 'পাসওয়ার্ড পরিবর্তন করুন',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const DeveloperCreditFooter(),
        const SizedBox(height: 20),
      ],
    );
  }
}
