import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:csv/csv.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:universal_html/html.dart' as html;
import '../../../core/theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../models/time_slots.dart';
import '../../../providers/profile.dart';
import '../../../providers/reports_provider.dart';
import '../../../providers/rooms.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
    String? _selectedRoomId;
    DateTime? _selectedDate;
    int? _selectedSlotId;
    List<Map<String, dynamic>> _availableSessions = [];
    bool _isLoadingSessions = false;
    bool _isGenerating = false;

    ({String roomId, DateTime date, int slotId})? _currentParams;


  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
        if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadAvailableSessions();
    }
  }
  
  Future<void> _loadAvailableSessions() async {
    if (_selectedRoomId == null || _selectedDate == null) return;

    final profile = ref.read(profileProvider);
    if (profile == null) return;

    final dateStr =
        '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';

    setState(() {
      _isLoadingSessions = true;
      _availableSessions = [];
      _selectedSlotId = null;
    });

    final sessions = await Supabase.instance.client
        .from('sessions')
        .select()
        .eq('instructorId', profile.id)
        .eq('roomId', _selectedRoomId!)
        .eq('date', dateStr);

    setState(() {
      _availableSessions = List<Map<String, dynamic>>.from(sessions);
      _isLoadingSessions = false;
    });
  }

  void _generateReport() {
    //changed
        if (_selectedRoomId == null || _selectedDate == null || _selectedSlotId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a classroom, date, and time slot'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() {
      _isGenerating = true;
      _currentParams = (
        roomId: _selectedRoomId!,
        date: _selectedDate!,
        slotId: _selectedSlotId!,
      );
    });

    //changed
  }

  Future<void> _downloadCsv() async {
    if (_currentParams == null) return;

    final reportAsync = ref.read(
      attendanceReportProvider(_currentParams!).future,
    );
    final report = await reportAsync;

    if (report == null || !mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No report data available')));
      return;
    }

    // Build CSV data
    final rows = <List<String>>[
      ['Attendance Report'],
      [
        'Date:',
        '${report.date.year}-${report.date.month.toString().padLeft(2, '0')}-${report.date.day.toString().padLeft(2, '0')}',
      ],
      ['Room:', report.roomName],
      if (report.groupName != null) ['Group:', report.groupName!],
      [],
      ['Student Name', 'Student ID', 'Status', 'Time Scanned'],
      ...report.students.map(
        (s) => [
          s.name,
          s.id,
          s.isPresent ? 'Present' : 'Absent',
          s.scanTime != null
              ? '${s.scanTime!.hour.toString().padLeft(2, '0')}:${s.scanTime!.minute.toString().padLeft(2, '0')}'
              : '-',
        ],
      ),
      [],
      ['Summary'],
      ['Total Students:', '${report.totalCount}'],
      ['Present:', '${report.presentCount}'],
      ['Absent:', '${report.absentCount}'],
    ];

    final csv = const ListToCsvConverter().convert(rows);

    final dateStr =
        '${report.date.year}-${report.date.month.toString().padLeft(2, '0')}-${report.date.day.toString().padLeft(2, '0')}';
    final fileName =
        'attendance_report_${dateStr}_${report.roomName.replaceAll(' ', '_')}.csv';

    if (kIsWeb) {
      // Web: trigger browser download
      final blob = html.Blob([csv], 'text/csv');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = fileName;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);
    } else {
      // Mobile/Desktop: save to downloads/documents folder
      try {
        Directory? directory;
        if (Platform.isAndroid) {
          directory = Directory('/storage/emulated/0/Download');
          if (!await directory.exists()) {
            directory = await getExternalStorageDirectory();
          }
        } else if (Platform.isIOS) {
          directory = await getApplicationDocumentsDirectory();
        } else {
          directory = await getDownloadsDirectory();
        }

        if (directory == null) {
          directory = await getTemporaryDirectory();
        }

        final filePath = '${directory.path}/$fileName';
        final file = File(filePath);
        await file.writeAsString(csv);

        await OpenFilex.open(filePath);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error saving CSV: $e')));
        }
      }
    }
  }

  Future<void> _downloadPdf() async {
    if (_currentParams == null) return;

    final reportAsync = ref.read(
      attendanceReportProvider(_currentParams!).future,
    );
    final report = await reportAsync;

    if (report == null || !mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No report data available')));
      return;
    }

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Attendance Report',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Row(
                children: [
                  pw.Text(
                    'Date: ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    '${report.date.year}-${report.date.month.toString().padLeft(2, '0')}-${report.date.day.toString().padLeft(2, '0')}',
                  ),
                ],
              ),
              pw.Row(
                children: [
                  pw.Text(
                    'Room: ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(report.roomName),
                ],
              ),
              if (report.groupName != null)
                pw.Row(
                  children: [
                    pw.Text(
                      'Group: ',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(report.groupName!),
                  ],
                ),
              pw.SizedBox(height: 20),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(),
                        color: PdfColors.grey300,
                      ),
                      child: pw.Text('Total: ${report.totalCount}'),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(),
                        color: PdfColors.green100,
                      ),
                      child: pw.Text('Present: ${report.presentCount}'),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(),
                        color: PdfColors.red100,
                      ),
                      child: pw.Text('Absent: ${report.absentCount}'),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Table(
                border: pw.TableBorder.all(),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey300,
                    ),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Student Name',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Student ID',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Status',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Time Scanned',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  ...report.students.map(
                    (s) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(s.name),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(s.id),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            s.isPresent ? 'Present' : 'Absent',
                            style: pw.TextStyle(
                              color: s.isPresent
                                  ? PdfColors.green
                                  : PdfColors.red,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            s.scanTime != null
                                ? '${s.scanTime!.hour.toString().padLeft(2, '0')}:${s.scanTime!.minute.toString().padLeft(2, '0')}'
                                : '-',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    final bytes = await pdf.save();
    final dateStr =
        '${report.date.year}-${report.date.month.toString().padLeft(2, '0')}-${report.date.day.toString().padLeft(2, '0')}';
    final fileName =
        'attendance_report_${dateStr}_${report.roomName.replaceAll(' ', '_')}.pdf';

    if (kIsWeb) {
      // Web: trigger browser download
      final blob = html.Blob([bytes], 'application/pdf');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = fileName;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);
    } else {
      // Mobile/Desktop: save to downloads/documents folder
      try {
        Directory? directory;
        if (Platform.isAndroid) {
          directory = Directory('/storage/emulated/0/Download');
          if (!await directory.exists()) {
            directory = await getExternalStorageDirectory();
          }
        } else if (Platform.isIOS) {
          directory = await getApplicationDocumentsDirectory();
        } else {
          directory = await getDownloadsDirectory();
        }

        if (directory == null) {
          directory = await getTemporaryDirectory();
        }

        final filePath = '${directory.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(bytes);

        await OpenFilex.open(filePath);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error saving PDF: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomsAsync = ref.watch(allRoomsMapProvider);
    final roomsMap = roomsAsync.value ?? const <String, String>{};
    final roomItems = roomsMap.entries
        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
        .toList();

    // Watch report provider if params are set
    final reportAsync = _currentParams != null
        ? ref.watch(attendanceReportProvider(_currentParams!))
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Attendance Report',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 24),

          // Generate form
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Generate Report',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel(text: 'Select Classroom'),
                          const SizedBox(height: 8),
                          _DropdownField(
                            hint: 'Choose a classroom',
                            value: _selectedRoomId,
                            items: roomItems,
                            onChanged: (val) {
                              setState(() => _selectedRoomId = val);
                              _loadAvailableSessions();
                            },

                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel(text: 'Select Date'),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _pickDate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.inputFill,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _selectedDate != null
                                    ? '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}'
                                    : 'Pick a date',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: _selectedDate != null
                                      ? AppTheme.textDark
                                      : AppTheme.textLight,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                //added
                if (_isLoadingSessions) ...[
                const SizedBox(height: 16),
                const Center(child: CircularProgressIndicator()),
              ] else if (_availableSessions.isNotEmpty) ...[
                const SizedBox(height: 16),
                const _FieldLabel(text: 'Select Time Slot'),
                const SizedBox(height: 8),
                _DropdownField(
                  hint: 'Choose a time slot',
                  value: _selectedSlotId?.toString(),
                  items: _availableSessions.map((s) {
                    final slotId =
                        int.tryParse(s['slotId']?.toString() ?? '') ?? 0;
                    final slot = timeSlots.firstWhere(
                      (t) => t.index == slotId,
                      orElse: () => timeSlots.first,
                    );
                    final startTime = TimeOfDay.fromDateTime(slot.start).format(context);
                    final endTime = TimeOfDay.fromDateTime(slot.end).format(context);
                    final label = '$startTime - $endTime';

                    return DropdownMenuItem(
                      value: slotId.toString(),
                      child: Text(label),
                    );
                  }).toList(),
                  onChanged: (val) => setState(
                      () => _selectedSlotId = int.tryParse(val ?? '')),
                ),
              ] else if (_selectedRoomId != null &&
                  _selectedDate != null &&
                  !_isLoadingSessions) ...[
                const SizedBox(height: 16),
                const Text(
                  'No sessions found for the selected classroom and date.',
                  style: TextStyle(
                      color: AppTheme.textMedium, fontSize: 13),
                ),
              ],
                //added
                
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _generateReport,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: AppTheme.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Generate Report',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Report results
          if (_isGenerating && reportAsync != null) ...[
            const SizedBox(height: 24),
            reportAsync.when(
              data: (report) {
                if (report == null) {
                  return Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: const Center(
                      child: Text(
                        'No session found for the selected classroom and date.',
                        style: TextStyle(
                          color: AppTheme.textMedium,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                }
                return _ReportResults(
                  report: report,
                  onDownloadCsv: _downloadCsv,
                  onDownloadPdf: _downloadPdf,
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Center(
                  child: Text(
                    'Error loading report: $err',
                    style: const TextStyle(color: AppTheme.error),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  } /////
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.textDark,
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String hint;
  final String? value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;

  const _DropdownField({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: const TextStyle(fontSize: 14, color: AppTheme.textLight),
          ),
          items: items,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 14, color: AppTheme.textDark),
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: AppTheme.textMedium,
          ),
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textMedium),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTableHeader extends StatelessWidget {
  const _ReportTableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppTheme.textDark,
    );
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('Student Name', style: style)),
          Expanded(flex: 2, child: Text('Student ID', style: style)),
          Expanded(flex: 2, child: Text('Status', style: style)),
          Expanded(flex: 2, child: Text('Time Scanned', style: style)),
        ],
      ),
    );
  }
}

class _ReportTableRow extends StatelessWidget {
  final ReportStudentRecord student;

  const _ReportTableRow({required this.student});

  @override
  Widget build(BuildContext context) {
    final isPresent = student.isPresent;
    const style = TextStyle(fontSize: 13, color: AppTheme.textDark);
    final timeStr = student.scanTime != null
        ? '${student.scanTime!.hour.toString().padLeft(2, '0')}:${student.scanTime!.minute.toString().padLeft(2, '0')}'
        : '-';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(flex: 3, child: Text(student.name, style: style)),
              Expanded(flex: 2, child: Text(student.id, style: style)),
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isPresent
                        ? AppTheme.successLight
                        : AppTheme.errorLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isPresent ? 'Present' : 'Absent',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isPresent ? AppTheme.success : AppTheme.error,
                    ),
                  ),
                ),
              ),
              Expanded(flex: 2, child: Text(timeStr, style: style)),
            ],
          ),
        ),
        const Divider(color: AppTheme.border, height: 1),
      ],
    );
  }
}

class _ReportResults extends StatelessWidget {
  final AttendanceReport report;
  final VoidCallback onDownloadCsv;
  final VoidCallback onDownloadPdf;

  const _ReportResults({
    required this.report,
    required this.onDownloadCsv,
    required this.onDownloadPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Attendance Summary',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    if (report.groupName != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Group: ${report.groupName}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMedium,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onDownloadCsv,
                icon: const Icon(Icons.description_outlined, size: 16),
                label: const Text('Download CSV'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textDark,
                  side: const BorderSide(color: AppTheme.border),
                  textStyle: const TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: onDownloadPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                label: const Text('Download PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textDark,
                  side: const BorderSide(color: AppTheme.border),
                  textStyle: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Stats
          Row(
            children: [
              _StatBox(
                label: 'Total Students',
                value: '${report.totalCount}',
                color: AppTheme.textDark,
                bgColor: AppTheme.background,
              ),
              const SizedBox(width: 16),
              _StatBox(
                label: 'Present',
                value: '${report.presentCount}',
                color: AppTheme.success,
                bgColor: AppTheme.successLight,
              ),
              const SizedBox(width: 16),
              _StatBox(
                label: 'Absent',
                value: '${report.absentCount}',
                color: AppTheme.error,
                bgColor: AppTheme.errorLight,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Table
          const _ReportTableHeader(),
          const Divider(color: AppTheme.border),
          if (report.students.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text(
                  'No students in this session group',
                  style: TextStyle(color: AppTheme.textMedium, fontSize: 14),
                ),
              ),
            )
          else
            ...report.students.map((s) => _ReportTableRow(student: s)),
        ],
      ),
    );
  }
}
