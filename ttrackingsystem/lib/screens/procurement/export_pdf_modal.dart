// lib/screens/procurement/export_pdf_modal.dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../../services/procurement_service.dart';

class ExportPdfModal extends StatefulWidget {
  const ExportPdfModal({super.key});

  @override
  State<ExportPdfModal> createState() => _ExportPdfModalState();
}

class _ExportPdfModalState extends State<ExportPdfModal> {
  String _selectedPeriod = 'monthly';
  bool _isExporting = false;

  Future<void> _handleExportAndSave() async {
    setState(() => _isExporting = true);

    // 1. Download raw PDF bytes from Django backend
    final result = await ProcurementService.downloadTripsPDF(_selectedPeriod);

    setState(() => _isExporting = false);

    if (!mounted) return;

    if (result['success'] == true) {
      final List<int> bytes = result['bytes'] ?? [];
      final String timestamp = DateTime.now().millisecondsSinceEpoch
          .toString()
          .substring(7);
      final String filename =
          'procurement_${_selectedPeriod}_report_$timestamp.pdf';

      try {
        // 💾 2. PHYSICALLY SAVE FILE TO ANDROID DOWNLOAD FOLDER
        String savedPath = '';

        // Standard Android Downloads directory:
        final Directory downloadDir = Directory('/storage/emulated/0/Download');
        if (await downloadDir.exists()) {
          final File file = File('${downloadDir.path}/$filename');
          await file.writeAsBytes(bytes, flush: true);
          savedPath = file.path;
        } else {
          // Fallback path
          final Directory systemTemp = Directory.systemTemp;
          final File file = File('${systemTemp.path}/$filename');
          await file.writeAsBytes(bytes, flush: true);
          savedPath = file.path;
        }

        if (!mounted) return;
        Navigator.pop(context);

        // 3. SHOW DIALOG CONFIRMING WHERE THE FILE IS SAVED
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Colors.tealAccent),
            ),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.tealAccent),
                SizedBox(width: 8),
                Text(
                  'PDF Saved to Phone!',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your $_selectedPeriod report is saved to your phone storage:',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.folder_open,
                        color: Colors.amber,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          savedPath,
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Open your phone\'s "Files" or "Downloads" app to view and share it.',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } catch (e) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving file: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } else {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Export failed: ${result['message']}'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(
        color: Color(0xFF1E293B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(Icons.picture_as_pdf, color: Colors.tealAccent, size: 24),
              SizedBox(width: 10),
              Text(
                'Export PDF Report to Phone',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Select period. The PDF will be saved directly into your phone\'s Downloads folder:',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 18),

          _PeriodRadio(
            title: 'Daily Report',
            subtitle: 'Trips completed and approved today',
            value: 'daily',
            groupValue: _selectedPeriod,
            onChanged: (val) => setState(() => _selectedPeriod = val!),
          ),
          _PeriodRadio(
            title: 'Weekly Report',
            subtitle: 'Last 7 days of trip records',
            value: 'weekly',
            groupValue: _selectedPeriod,
            onChanged: (val) => setState(() => _selectedPeriod = val!),
          ),
          _PeriodRadio(
            title: 'Monthly Report (Recommended)',
            subtitle: 'All approved trips for the current month',
            value: 'monthly',
            groupValue: _selectedPeriod,
            onChanged: (val) => setState(() => _selectedPeriod = val!),
          ),

          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: _isExporting ? null : _handleExportAndSave,
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.download_for_offline),
            label: Text(
              _isExporting
                  ? 'Generating & Saving PDF...'
                  : 'Download & Save ${_selectedPeriod.toUpperCase()} PDF',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodRadio extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final String groupValue;
  final ValueChanged<String?> onChanged;

  const _PeriodRadio({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? Colors.teal.withValues(alpha: 0.15)
            : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? Colors.tealAccent : Colors.white12,
        ),
      ),
      child: RadioListTile<String>(
        value: value,
        groupValue: groupValue,
        onChanged: onChanged,
        activeColor: Colors.tealAccent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
        ),
      ),
    );
  }
}
