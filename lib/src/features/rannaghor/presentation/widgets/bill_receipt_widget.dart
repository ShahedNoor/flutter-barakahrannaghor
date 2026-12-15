import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/member_account.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../../domain/utils/bangla_format.dart';
import '../bloc/rannaghor_cubit.dart';

class _FoodLineItem {
  _FoodLineItem({
    required this.mealLabel,
    required this.rate,
    required this.count,
  });

  final String mealLabel;
  final int rate;
  int count;

  int get subtotal => rate * count;
}

/// Modern, detailed itemized Bangla receipt for "বারাকাহ হাউস"
/// with 1-tap PNG image capture & WhatsApp/system sharing.
class BillReceiptWidget extends StatefulWidget {
  const BillReceiptWidget({super.key, required this.state});

  final RannaghorState state;

  @override
  State<BillReceiptWidget> createState() => _BillReceiptWidgetState();
}

class _BillReceiptWidgetState extends State<BillReceiptWidget> {
  final GlobalKey _receiptKey = GlobalKey();
  String? _selectedMemberId;
  late String _rentMonth;
  late String _foodMonth;
  final _adjustCtrl = TextEditingController(text: '0');
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    final now = widget.state.now;
    _rentMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final prev = DateTime(now.year, now.month - 1, 1);
    _foodMonth = '${prev.year}-${prev.month.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _adjustCtrl.dispose();
    super.dispose();
  }

  List<String> _recentMonths(DateTime now) {
    final list = <String>[];
    for (var offset = -6; offset <= 2; offset++) {
      final d = DateTime(now.year, now.month + offset, 1);
      list.add('${d.year}-${d.month.toString().padLeft(2, '0')}');
    }
    return list;
  }

  Future<void> _shareReceiptPng(MemberAccount member) async {
    setState(() => _sharing = true);
    try {
      final boundary = _receiptKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/barakah_bill_seat_${member.seatNumber}_$_rentMonth.png',
      );
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text:
              'বারাকাহ হাউস — সিট ${toBanglaDigits(member.seatNumber)} (${member.name}) মাসিক বিল রশিদ',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('রশিদ ছবি তৈরি করতে সমস্যা হয়েছে।'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = widget.state.members;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (members.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'বিল জেনারেট করতে আগে কমপক্ষে একজন সদস্য যোগ করুন।',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
        ),
      );
    }

    final member = members.firstWhere(
      (m) => m.id == _selectedMemberId,
      orElse: () => members.first,
    );
    final months = _recentMonths(widget.state.now);

    // Aggregate itemized food bills for `_foodMonth` grouped by meal name + rate
    final foodMap = <String, _FoodLineItem>{};
    var totalMeals = 0;

    widget.state.orders.forEach((dateISO, seatMap) {
      if (!dateISO.startsWith(_foodMonth)) return;
      final rec = seatMap[member.seatNumber];
      if (rec == null) return;
      final dayMenu = widget.state.menuForDateISO(dateISO);

      for (final meal in MealType.order) {
        final cnt = rec.countFor(meal);
        if (cnt <= 0) continue;
        totalMeals += cnt;
        final rate = dayMenu.forMeal(meal).price;
        final key = '${meal.key}_$rate';
        final existing = foodMap[key];
        if (existing != null) {
          existing.count += cnt;
        } else {
          foodMap[key] = _FoodLineItem(
            mealLabel: meal.fullBangla,
            rate: rate,
            count: cnt,
          );
        }
      }
    });

    final foodItems = foodMap.values.toList()
      ..sort((a, b) => a.rate.compareTo(b.rate));
    final foodTotal = foodItems.fold<int>(0, (s, e) => s + e.subtotal);

    // Custom bills applicable to `_rentMonth` or recurring
    final applicableBills = member.customBills
        .where((b) => b.month == 'recurring' || b.month == _rentMonth)
        .toList();
    final customTotal = applicableBills.fold<int>(0, (s, b) => s + b.amount);
    final adjustment =
        int.tryParse(normalizeDigits(_adjustCtrl.text).trim()) ?? 0;
    final grandTotal = member.roomRent + foodTotal + customTotal + adjustment;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Controls Card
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
              Text(
                'মাসিক বিল রশিদ তৈরি করুন',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text('সদস্য নির্বাচন করুন', style: textTheme.titleSmall),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: member.id,
                isExpanded: true,
                items: [
                  for (final m in members)
                    DropdownMenuItem(
                      value: m.id,
                      child: Text(
                        'সিট ${toBanglaDigits(m.seatNumber)} — ${m.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _selectedMemberId = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ভাড়ার মাস', style: textTheme.titleSmall),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: months.contains(_rentMonth)
                              ? _rentMonth
                              : months.first,
                          isExpanded: true,
                          items: [
                            for (final ym in months)
                              DropdownMenuItem(
                                value: ym,
                                child: Text(
                                  formatBanglaMonthYear(ym),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _rentMonth = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ফুড বিলের মাস', style: textTheme.titleSmall),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: months.contains(_foodMonth)
                              ? _foodMonth
                              : months.first,
                          isExpanded: true,
                          items: [
                            for (final ym in months)
                              DropdownMenuItem(
                                value: ym,
                                child: Text(
                                  formatBanglaMonthYear(ym),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _foodMonth = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('বকেয়া (+) বা ছাড় (-) সমন্বয় (ঐচ্ছিক)',
                  style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _adjustCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: '০'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _sharing ? null : () => _shareReceiptPng(member),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF117A37),
                    foregroundColor: Colors.white,
                  ),
                  icon: _sharing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.share_rounded),
                  label: Text(
                    _sharing
                        ? 'ছবি তৈরি হচ্ছে...'
                        : 'রশিদ ছবি (PNG) শেয়ার / সেভ করুন',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Modern Capturable Receipt Card
        RepaintBoundary(
          key: _receiptKey,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFD6CFC2), width: 1.8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF8B1528), Color(0xFFC81E3A)],
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'বারাকাহ হাউস',
                        style: textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'বাসা ভাড়া ও মাসিক ফুড বিল রশিদ',
                          style: textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Tenant info box
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF8F4),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE7E2D8)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ভাড়াটিয়া: ${member.name}',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'সিট নং-${toBanglaDigits(member.seatNumber)} · ${member.floor} · ${member.roomType}',
                              style: textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF57534E),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ভাড়ার মাস: ${formatBanglaMonthOnly(_rentMonth)}  |  ফুড বিল: ${formatBanglaMonthOnly(_foodMonth)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF0B4B8C),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Line 1: Room rent
                      _ReceiptRow(
                        title: 'মাসিক বাসা ভাড়া (${formatBanglaMonthOnly(_rentMonth)})',
                        amountText: '${toBanglaDigits(member.roomRent)} টাকা',
                        bold: true,
                      ),
                      const Divider(height: 18),

                      // Line 2: Detailed Food Bill Breakdown
                      Text(
                        'ফুড বিলের বিবরণ (${formatBanglaMonthOnly(_foodMonth)} · মোট ${toBanglaDigits(totalMeals)} টি মিল)',
                        style: textTheme.titleSmall?.copyWith(
                          color: const Color(0xFF117A37),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (foodItems.isEmpty)
                        Text(
                          'এই মাসে কোনো মিল অর্ডার নেই (০ টাকা)',
                          style: textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF78716C),
                          ),
                        )
                      else
                        for (final item in foodItems) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _ReceiptRow(
                              title:
                                  '${item.mealLabel} (${toBanglaDigits(item.count)} × ${toBanglaDigits(item.rate)} টাকা)',
                              amountText:
                                  '${toBanglaDigits(item.subtotal)} টাকা',
                            ),
                          ),
                        ],
                      const SizedBox(height: 4),
                      _ReceiptRow(
                        title: 'মোট ফুড বিল',
                        amountText: '${toBanglaDigits(foodTotal)} টাকা',
                        bold: true,
                      ),

                      // Custom Bills
                      if (applicableBills.isNotEmpty) ...[
                        const Divider(height: 18),
                        Text(
                          'অন্যান্য চার্জ',
                          style: textTheme.titleSmall?.copyWith(
                            color: const Color(0xFFD95B16),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final cb in applicableBills)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: _ReceiptRow(
                              title: cb.name,
                              amountText: '${toBanglaDigits(cb.amount)} টাকা',
                            ),
                          ),
                      ],

                      if (adjustment != 0) ...[
                        const Divider(height: 18),
                        _ReceiptRow(
                          title: adjustment > 0 ? 'বকেয়া সমন্বয়' : 'ছাড় সমন্বয়',
                          amountText:
                              '${adjustment > 0 ? '+' : ''}${toBanglaDigits(adjustment)} টাকা',
                          bold: true,
                        ),
                      ],

                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C1917),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'সর্বমোট প্রদেয়',
                              style: textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${toBanglaDigits(grandTotal)} টাকা',
                              style: textTheme.headlineSmall?.copyWith(
                                color: const Color(0xFFFBBF24),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'বিঃদ্রঃ অনুগ্রহ করে বাসা ভাড়া ও ফুড বিল প্রতি মাসের ১০ তারিখের মধ্যে পরিশোধ করুন, ধন্যবাদ।',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF57534E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.title,
    required this.amountText,
    this.bold = false,
  });

  final String title;
  final String amountText;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = bold
        ? textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)
        : textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(title, style: style)),
        const SizedBox(width: 8),
        Text(amountText, style: style),
      ],
    );
  }
}
