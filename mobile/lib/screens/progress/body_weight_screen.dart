import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/body_weight_entry.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class BodyWeightScreen extends StatefulWidget {
  const BodyWeightScreen({super.key, this.api, this.token});

  final ApiService? api;
  final String? token;

  @override
  State<BodyWeightScreen> createState() => _BodyWeightScreenState();
}

class _BodyWeightScreenState extends State<BodyWeightScreen> {
  BodyWeightHistoryData? _data;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.api != null && widget.token != null) {
      unawaited(_loadData());
    }
  }

  Future<void> _loadData() async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await api.getBodyWeightHistory(token);
      if (mounted) {
        setState(() => _data = result);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Failed to load body weight history.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openEntryDialog({BodyWeightEntry? existing}) async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) return;

    final weightController = TextEditingController(
      text: existing != null ? _formatWeightNumber(existing.weightKg) : '',
    );
    final noteController = TextEditingController(text: existing?.note ?? '');
    var selectedDate = existing?.recordedDate ?? DateTime.now();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        var isSubmitting = false;
        String? submitError;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'Record body weight' : 'Edit body weight',
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: weightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          hintText: 'e.g. 72.5',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final parsed = double.tryParse(value?.trim() ?? '');
                          if (parsed == null ||
                              !parsed.isFinite ||
                              parsed < kMinBodyWeightKg ||
                              parsed > kMaxBodyWeightKg) {
                            return 'Enter a weight between '
                                '${kMinBodyWeightKg.toInt()} and '
                                '${kMaxBodyWeightKg.toInt()} kg.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final maxDate = bodyWeightMaxDate();
                                final initial = selectedDate.isAfter(maxDate)
                                    ? maxDate
                                    : selectedDate;
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: initial,
                                  firstDate: bodyWeightMinDate(initial),
                                  lastDate: maxDate,
                                );
                                if (picked != null) {
                                  setDialogState(() => selectedDate = picked);
                                }
                              },
                        icon: const Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                        ),
                        label: Text('Date: ${_formatDate(selectedDate)}'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: noteController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Note (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (submitError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          submitError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          final weight = double.parse(
                            weightController.text.trim(),
                          );
                          setDialogState(() {
                            isSubmitting = true;
                            submitError = null;
                          });
                          try {
                            if (existing == null) {
                              await api.saveBodyWeight(
                                token,
                                weightKg: weight,
                                recordedDate: selectedDate,
                                note: noteController.text,
                              );
                            } else {
                              await api.updateBodyWeight(
                                token,
                                existing.id,
                                weightKg: weight,
                                recordedDate: selectedDate,
                                note: noteController.text,
                              );
                            }
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(true);
                            }
                          } on ApiException catch (error) {
                            setDialogState(() {
                              isSubmitting = false;
                              submitError = error.message;
                            });
                          } catch (_) {
                            setDialogState(() {
                              isSubmitting = false;
                              submitError = 'Failed to save measurement.';
                            });
                          }
                        },
                  child: Text(isSubmitting ? 'Saving...' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) {
      await _loadData();
    }
  }

  Future<void> _confirmDelete(BodyWeightEntry entry) async {
    final api = widget.api;
    final token = widget.token;
    if (api == null || token == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete measurement'),
          content: Text(
            'Delete ${_formatWeightNumber(entry.weightKg)} kg on '
            '${_formatDate(entry.recordedDate)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await api.deleteBodyWeight(token, entry.id);
      if (!mounted) return;
      if (_data != null) {
        final remaining = _data!.records
            .where((item) => item.id != entry.id)
            .toList();
        setState(() {
          _data = BodyWeightHistoryData(
            records: remaining,
            summary: _data!.summary,
          );
        });
      }
      await _loadData();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? AppColors.limeAccent
        : AppColors.limeAccentDark;
    final authenticated = widget.api != null && widget.token != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Body weight'),
        actions: [
          if (authenticated)
            IconButton(
              tooltip: 'Refresh',
              onPressed: _isLoading ? null : _loadData,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      floatingActionButton: authenticated
          ? FloatingActionButton.extended(
              onPressed: _isLoading ? null : () => _openEntryDialog(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add weight'),
            )
          : null,
      body: SafeArea(child: _buildBody(context, authenticated, accentColor)),
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool authenticated,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    if (!authenticated) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Sign in to track your body weight.'),
        ),
      );
    }

    if (_isLoading && _data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 44,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data =
        _data ??
        const BodyWeightHistoryData(
          records: [],
          summary: BodyWeightSummary(count: 0),
        );
    final summary = data.summary;
    final records = data.records;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
        children: [
          _buildSummaryGrid(context, summary, accentColor),
          const SizedBox(height: 16),
          _buildChartCard(context, records, accentColor),
          const SizedBox(height: 20),
          Text(
            'Weight history',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (records.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'No body weight measurements recorded yet. Tap "Add weight" '
                  'to log your first measurement.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else
            for (final entry in records) ...[
              _buildHistoryCard(context, entry, accentColor),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildSummaryGrid(
    BuildContext context,
    BodyWeightSummary summary,
    Color accentColor,
  ) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _SummaryTile(
          label: 'Latest',
          value: summary.latestWeightKg != null
              ? '${_formatWeightNumber(summary.latestWeightKg!)} kg'
              : '—',
          accentColor: accentColor,
        ),
        _SummaryTile(
          label: 'Previous',
          value: summary.previousWeightKg != null
              ? '${_formatWeightNumber(summary.previousWeightKg!)} kg'
              : '—',
          accentColor: accentColor,
        ),
        _SummaryTile(
          label: 'Last change',
          value: _formatSignedDelta(summary.changeFromPreviousKg),
          accentColor: accentColor,
        ),
        _SummaryTile(
          label: 'Total change',
          value: _formatSignedDelta(summary.totalChangeKg),
          accentColor: accentColor,
        ),
      ],
    );
  }

  Widget _buildChartCard(
    BuildContext context,
    List<BodyWeightEntry> recordsDesc,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    final chronological = recordsDesc.reversed.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weight trend',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (chronological.isEmpty)
              SizedBox(
                height: 120,
                child: Center(
                  child: Text(
                    'Add measurements to see your body weight trend.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              SizedBox(
                height: 160,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BodyWeightChartPainter(
                    entries: chronological,
                    lineColor: accentColor,
                    gridColor: theme.colorScheme.onSurface.withValues(
                      alpha: 0.14,
                    ),
                    labelStyle:
                        theme.textTheme.labelSmall ??
                        const TextStyle(fontSize: 11),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(
    BuildContext context,
    BodyWeightEntry entry,
    Color accentColor,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: accentColor.withValues(alpha: 0.16),
          child: Icon(Icons.monitor_weight_outlined, color: accentColor),
        ),
        title: Text(
          '${_formatWeightNumber(entry.weightKg)} kg',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_formatDate(entry.recordedDate)),
            if (entry.note != null) Text(entry.note!),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _openEntryDialog(existing: entry),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _confirmDelete(entry),
            ),
          ],
        ),
      ),
    );
  }

  String _formatWeightNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String _formatSignedDelta(double? delta) {
    if (delta == null) return '—';
    final prefix = delta > 0 ? '+' : '';
    return '$prefix${_formatWeightNumber(delta)} kg';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 155,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BodyWeightChartPainter extends CustomPainter {
  _BodyWeightChartPainter({
    required this.entries,
    required this.lineColor,
    required this.gridColor,
    required this.labelStyle,
  });

  final List<BodyWeightEntry> entries;
  final Color lineColor;
  final Color gridColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;

    const leftPad = 42.0;
    const rightPad = 12.0;
    const topPad = 12.0;
    const bottomPad = 24.0;
    final chartWidth = math.max(1.0, size.width - leftPad - rightPad);
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);

    var minW = entries.first.weightKg;
    var maxW = entries.first.weightKg;
    for (final entry in entries) {
      if (entry.weightKg < minW) minW = entry.weightKg;
      if (entry.weightKg > maxW) maxW = entry.weightKg;
    }
    if ((maxW - minW).abs() < 0.1) {
      minW -= 1.0;
      maxW += 1.0;
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(leftPad, topPad),
      Offset(leftPad + chartWidth, topPad),
      gridPaint,
    );
    canvas.drawLine(
      Offset(leftPad, topPad + chartHeight),
      Offset(leftPad + chartWidth, topPad + chartHeight),
      gridPaint,
    );

    _drawLabel(canvas, maxW.toStringAsFixed(1), Offset(0, topPad - 6));
    _drawLabel(
      canvas,
      minW.toStringAsFixed(1),
      Offset(0, topPad + chartHeight - 8),
    );

    final firstDate = entries.first.recordedDate;
    final totalDays = entries.last.recordedDate.difference(firstDate).inDays;

    final points = <Offset>[];
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final xRatio = totalDays <= 0
          ? (entries.length == 1 ? 0.5 : i / (entries.length - 1))
          : entry.recordedDate.difference(firstDate).inDays / totalDays;
      final yRatio = (entry.weightKg - minW) / (maxW - minW);
      points.add(
        Offset(
          leftPad + xRatio * chartWidth,
          topPad + chartHeight - (yRatio * chartHeight),
        ),
      );
    }

    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      final linePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path, linePaint);
    }

    final dotPaint = Paint()..color = lineColor;
    for (final point in points) {
      canvas.drawCircle(point, 4.5, dotPaint);
    }

    final firstLabel = '${firstDate.month}/${firstDate.day}';
    _drawLabel(canvas, firstLabel, Offset(leftPad, topPad + chartHeight + 6));
    if (entries.length > 1) {
      final lastDate = entries.last.recordedDate;
      final lastLabel = '${lastDate.month}/${lastDate.day}';
      _drawLabel(
        canvas,
        lastLabel,
        Offset(leftPad + chartWidth - 28, topPad + chartHeight + 6),
      );
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _BodyWeightChartPainter oldDelegate) {
    return oldDelegate.entries != entries || oldDelegate.lineColor != lineColor;
  }
}
