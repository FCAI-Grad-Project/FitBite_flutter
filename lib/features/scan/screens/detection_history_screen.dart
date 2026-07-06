import 'dart:async';
import 'package:flutter/material.dart';
import '../models/scan_result.dart';
import '../services/scan_service.dart';

const _kGreen = Color(0xFF78B13F);

class DetectionHistoryScreen extends StatefulWidget {
  const DetectionHistoryScreen({super.key});

  @override
  State<DetectionHistoryScreen> createState() => _DetectionHistoryScreenState();
}

class _DetectionHistoryScreenState extends State<DetectionHistoryScreen> {
  final _service = ScanService();
  List<DetectionRecord> _records = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final records = await _service.getHistory(limit: 20);
      if (mounted) setState(() => _records = records);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF1B1B1B),
        title: const Text('Detection History',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        centerTitle: true,
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _kGreen));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
                style: TextButton.styleFrom(foregroundColor: _kGreen),
              ),
            ],
          ),
        ),
      );
    }
    if (_records.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.camera_alt_outlined, size: 52, color: Colors.grey[300]),
            const SizedBox(height: 12),
            const Text('No scans yet',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey)),
            const SizedBox(height: 6),
            const Text('Scanned food results will appear here',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: _kGreen,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _records.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _recordCard(_records[i]),
      ),
    );
  }

  Widget _recordCard(DetectionRecord record) {
    final bool completed = record.status == 'completed';
    final bool failed = record.status == 'failed';

    return GestureDetector(
      onTap: completed && record.result != null
          ? () => _showDetail(context, record)
          : null,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EDE8)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            // Status indicator
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: completed
                    ? _kGreen.withValues(alpha: 0.12)
                    : failed
                        ? Colors.red.withValues(alpha: 0.10)
                        : Colors.orange.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                completed
                    ? Icons.check_circle_outline_rounded
                    : failed
                        ? Icons.error_outline_rounded
                        : Icons.hourglass_empty_rounded,
                color: completed
                    ? _kGreen
                    : failed
                        ? Colors.red
                        : Colors.orange,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    completed && record.result != null
                        ? _itemNames(record.result!)
                        : failed
                            ? 'Detection failed'
                            : 'Processing…',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1B1B)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDate(record.createdAt),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            // Calories badge
            if (completed && record.result != null) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FFE4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${record.result!.totalCalories.toInt()} kcal',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _kGreen),
                ),
              ),
            ],
            if (completed) ...[
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: Colors.grey),
            ],
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, DetectionRecord record) {
    final r = record.result!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Scan Details',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                    Text(
                      _formatDate(record.createdAt),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ...r.items.map(_detailItemCard),
                    const SizedBox(height: 12),
                    _detailTotalCard(r),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailItemCard(DetectionItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(_capitalize(item.name),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _kGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${item.confidence.toStringAsFixed(0)}%',
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700, color: _kGreen)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
              item.isCountBased
                  ? '${item.count.toInt()} pcs  ·  ${item.calories.toInt()} kcal'
                  : '${item.grams.toInt()} g  ·  ${item.calories.toInt()} kcal',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          Row(
            children: [
              _chip('P', item.proteinG, const Color(0xFF4CAF50)),
              const SizedBox(width: 6),
              _chip('C', item.carbsG, const Color(0xFFFF8F00)),
              const SizedBox(width: 6),
              _chip('F', item.fatG, const Color(0xFF9C27B0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailTotalCard(FoodScanResult r) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FFE4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800, color: _kGreen)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _totalStat('Calories', '${r.totalCalories.toInt()}', 'kcal',
                  const Color(0xFFFF6B35)),
              _totalStat('Protein', r.totalProteinG.toStringAsFixed(1), 'g',
                  const Color(0xFF4CAF50)),
              _totalStat('Carbs', r.totalCarbsG.toStringAsFixed(1), 'g',
                  const Color(0xFFFF8F00)),
              _totalStat('Fat', r.totalFatG.toStringAsFixed(1), 'g',
                  const Color(0xFF9C27B0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, double value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$label ${value.toStringAsFixed(1)}g',
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Widget _totalStat(String label, String value, String unit, Color color) {
    return Column(
      children: [
        RichText(
          text: TextSpan(children: [
            TextSpan(
                text: value,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            TextSpan(
                text: unit,
                style: TextStyle(fontSize: 11, color: color)),
          ]),
        ),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF888888))),
      ],
    );
  }

  String _itemNames(FoodScanResult r) {
    return r.items.map((e) => _capitalize(e.name)).join(', ');
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today ${_time(dt)}';
    if (diff == 1) return 'Yesterday ${_time(dt)}';
    return '${dt.day}/${dt.month}/${dt.year} ${_time(dt)}';
  }

  String _time(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
