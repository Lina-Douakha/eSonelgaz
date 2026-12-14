import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import '../../../models/audit_log.dart';

class SonelgazColors {
  static const Color blueSonelgaz = Color(0xFF003DA5);
  static const Color orangeSonelgaz = Color(0xFFFF8C00);
  static const Color lightBlueBg = Color(0xFFF0F4FF);
  static const Color darkText = Color(0xFF1F2937);
  static const Color lightText = Color(0xFF6B7280);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningOrange = Color(0xFFF59E0B);
}

class ExportTab extends StatefulWidget {
  final List<AuditLog> logs;

  const ExportTab({
    Key? key,
    required this.logs,
  }) : super(key: key);

  @override
  State<ExportTab> createState() => _ExportTabState();
}

class _ExportTabState extends State<ExportTab> {
  bool _isExporting = false;
  String? _lastExportedFilePath;

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy HH:mm:ss').format(date);
  }

  String _formatDateFile(DateTime date) {
    return DateFormat('yyyy-MM-dd_HH-mm-ss').format(date);
  }

  Map<String, dynamic> _getLogMap(AuditLog log) {
    return {
      _getTranslationFr('user'): log.userId,
      _getTranslationFr('role'): log.userRole,
      _getTranslationFr('timestamp'): _formatDate(log.timestamp),
      _getTranslationFr('action'): log.actionType.toString().split('.').last,
      _getTranslationFr('changes'): log.changesSummary,
    };
  }

  Future<String> _getSaveDirectory() async {
    final dir = await getDownloadsDirectory();
    if (dir != null) {
      return dir.path;
    } else {
      final fallback = await getApplicationDocumentsDirectory();
      return fallback.path;
    }
  }

  void _showExportDialog(String fileName, String fileType, String filePath) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.check_circle, color: SonelgazColors.successGreen, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'fichierExporte'.tr(),
                  style: TextStyle(
                    color: SonelgazColors.darkText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Icon(Icons.close, size: 24, color: SonelgazColors.lightText),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SonelgazColors.lightBlueBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: SonelgazColors.blueSonelgaz.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'nomFichier'.tr(),
                        style: TextStyle(
                          fontSize: 12,
                          color: SonelgazColors.lightText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              fileName,
                              style: TextStyle(
                                fontSize: 14,
                                color: SonelgazColors.darkText,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'monospace',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: fileName));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('nomCopiee'.tr()),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                            child: Icon(
                              Icons.copy,
                              size: 16,
                              color: SonelgazColors.blueSonelgaz,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'nombreLignes'.tr() + ', ${widget.logs.length}',
                  style: TextStyle(
                    fontSize: 13,
                    color: SonelgazColors.lightText,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'format'.tr() + ', $fileType',
                  style: TextStyle(
                    fontSize: 13,
                    color: SonelgazColors.lightText,
                  ),
                ),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                OpenFile.open(filePath);
              },
              icon: Icon(Icons.visibility),
              label: Text('voir'.tr()),
              style: ElevatedButton.styleFrom(
                backgroundColor: SonelgazColors.blueSonelgaz,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportExcel() async {
    if (widget.logs.isEmpty) {
      _showEmptySnackbar();
      return;
    }

    try {
      setState(() => _isExporting = true);

      String dirPath = await _getSaveDirectory();

      var excel = Excel.createExcel();
      var sheet = excel['Audit Logs'];

      final firstLog = _getLogMap(widget.logs.first);
      final headers = firstLog.keys.toList();

      for (int i = 0; i < headers.length; i++) {
        var cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = headers[i];
        cell.cellStyle = CellStyle(
          bold: true,
          backgroundColorHex: '#003DA5',
          fontColorHex: '#FFFFFF',
          horizontalAlign: HorizontalAlign.Center,
          verticalAlign: VerticalAlign.Center,
        );
      }

      for (int rowIndex = 0; rowIndex < widget.logs.length; rowIndex++) {
        final logMap = _getLogMap(widget.logs[rowIndex]);
        for (int colIndex = 0; colIndex < headers.length; colIndex++) {
          var cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: rowIndex + 1));
          cell.value = logMap[headers[colIndex]]?.toString() ?? '';
        }
      }

      for (int i = 0; i < headers.length; i++) {
        sheet.setColumnWidth(i, 20);
      }

      final fileName = 'audit_logs_${_formatDateFile(DateTime.now())}.xlsx';
      final filePath = '$dirPath/$fileName';
      final bytes = excel.encode();

      File(filePath).writeAsBytesSync(bytes as List<int>);

      if (mounted) {
        _lastExportedFilePath = filePath;
        _showExportDialog(fileName, 'Excel (.xlsx)', filePath);
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('erreurExcel'.tr());
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _exportCsv() async {
    if (widget.logs.isEmpty) {
      _showEmptySnackbar();
      return;
    }

    try {
      setState(() => _isExporting = true);

      String dirPath = await _getSaveDirectory();

      final firstLog = _getLogMap(widget.logs.first);
      final headers = firstLog.keys.toList();

      final csvHeader = headers.map((h) => '"$h"').join(',');
      final csvRows = widget.logs.map((log) {
        final logMap = _getLogMap(log);
        return headers.map((h) => '"${logMap[h]?.toString().replaceAll('"', '""') ?? ''}"').join(',');
      }).toList();

      final csv = '$csvHeader\n${csvRows.join('\n')}';
      final fileName = 'audit_logs_${_formatDateFile(DateTime.now())}.csv';
      final filePath = '$dirPath/$fileName';
      final bytes = utf8.encode(csv);

      File(filePath).writeAsBytesSync(bytes);

      if (mounted) {
        _lastExportedFilePath = filePath;
        _showExportDialog(fileName, 'CSV (.csv)', filePath);
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('erreurCSV'.tr());
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _exportJson() async {
    if (widget.logs.isEmpty) {
      _showEmptySnackbar();
      return;
    }

    try {
      setState(() => _isExporting = true);

      String dirPath = await _getSaveDirectory();

      final data = widget.logs.map((log) => _getLogMap(log)).toList();
      final json = jsonEncode(data);
      final fileName = 'audit_logs_${_formatDateFile(DateTime.now())}.json';
      final filePath = '$dirPath/$fileName';
      final bytes = utf8.encode(json);

      File(filePath).writeAsBytesSync(bytes);

      if (mounted) {
        _lastExportedFilePath = filePath;
        _showExportDialog(fileName, 'JSON (.json)', filePath);
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('erreurJSON'.tr());
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  String _getTranslationFr(String key) {
    final frenchTranslations = {
      'timestamp': 'Date et heure',
      'user': 'Utilisateur',
      'role': 'Rôle',
      'action': 'Action',
      'changes': 'Changements',
      'yes': 'Oui',
      'no': 'Non',
      'rapportAudit': 'Rapport d\'Audit',
      'dateExport': 'Date d\'export',
      'nombreLogs': 'Nombre de logs',
      'infoDocument': 'Ce document a été généré automatiquement par le système de gestion des audits',
    };

    return frenchTranslations[key] ?? key;
  }

  Future<void> _exportPdf() async {
    if (widget.logs.isEmpty) {
      _showEmptySnackbar();
      return;
    }

    try {
      setState(() => _isExporting = true);

      String dirPath = await _getSaveDirectory();

      final pdf = pw.Document();
      final pageSize = PdfPageFormat.a4.copyWith(
        marginBottom: 20,
        marginTop: 20,
        marginLeft: 15,
        marginRight: 15,
      );

      final headers = [
        _getTranslationFr('user'),
        _getTranslationFr('role'),
        _getTranslationFr('timestamp'),
        _getTranslationFr('action'),
        _getTranslationFr('changes'),
      ];

      final rows = widget.logs.map((log) {
        final changesSummary = log.changesSummary
            .replaceAll('→', 'vers')
            .replaceAll('->', 'vers')
            .replaceAll('⟶', 'vers')
            .replaceAll('➜', 'vers');
        
        return [
          log.userId,
          log.userRole,
          _formatDate(log.timestamp),
          log.actionType.toString().split('.').last,
          changesSummary,
        ];
      }).toList();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: pageSize,
          build: (pw.Context context) {
            return [
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      _getTranslationFr('rapportAudit'),
                      style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('${_getTranslationFr('dateExport')}, ${_formatDate(DateTime.now())}'),
                  pw.Text('${_getTranslationFr('nombreLogs')}, ${widget.logs.length}'),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                headers: headers,
                data: rows,
                cellStyle: pw.TextStyle(fontSize: 9),
                headerStyle: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF003DA5),
                ),
                rowDecoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(width: 0.5),
                  ),
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Divider(),
              pw.Text(
                _getTranslationFr('infoDocument'),
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
              ),
            ];
          },
        ),
      );

      final fileName = 'audit_logs_${_formatDateFile(DateTime.now())}.pdf';
      final filePath = '$dirPath/$fileName';
      final bytes = await pdf.save();

      File(filePath).writeAsBytesSync(bytes);

      if (mounted) {
        _lastExportedFilePath = filePath;
        _showExportDialog(fileName, 'PDF (.pdf)', filePath);
      }
    } catch (e) {
      if (mounted) {
        _showErrorMessage('Erreur lors de l\'export PDF');
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  void _showEmptySnackbar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text('aucunLog'.tr())),
          ],
        ),
        backgroundColor: SonelgazColors.warningOrange,
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: SonelgazColors.successGreen,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red[600],
        duration: Duration(seconds: 3),
      ),
    );
  }

  Widget _buildExportCard({
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
    required Color buttonColor,
    required VoidCallback onPressed,
    required bool isLoading,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: SonelgazColors.borderLight, width: 1),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: iconColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: iconColor, size: 24),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: SonelgazColors.darkText,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          description,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: SonelgazColors.lightText,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: isLoading
                      ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                      : Icon(Icons.create, size: 18),
                  label: Text(isLoading ? 'telechargement'.tr() : 'generer'.tr()),
                  onPressed: isLoading ? null : onPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: buttonColor.withOpacity(0.6),
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SonelgazColors.lightBlueBg,
        border: Border.all(color: SonelgazColors.blueSonelgaz.withOpacity(0.3), width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: SonelgazColors.blueSonelgaz, size: 20),
              SizedBox(width: 12),
              Text(
                'infoExport'.tr(),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: SonelgazColors.darkText,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.storage,
            label: 'nombreLogs'.tr() + ',',
            value: '${widget.logs.length}',
          ),
          SizedBox(height: 8),
          _buildInfoRow(
            icon: Icons.calendar_today,
            label: 'dateExport'.tr() + ',',
            value: _formatDate(DateTime.now()),
          ),
          SizedBox(height: 8),
          _buildInfoRow(
            icon: Icons.security,
            label: 'format'.tr() + ',',
            value: 'Excel, PDF, CSV, JSON',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: SonelgazColors.blueSonelgaz),
        SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: SonelgazColors.lightText,
          ),
        ),
        SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: SonelgazColors.darkText,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = widget.logs.isEmpty;

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.download_rounded, color: SonelgazColors.blueSonelgaz, size: 28),
                  SizedBox(width: 12),
                  Text(
                    'exportLogs'.tr(),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: SonelgazColors.darkText,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                'selectionnerFormat'.tr(),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: SonelgazColors.lightText,
                ),
              ),
            ],
          ),
          SizedBox(height: 24),

          _buildInfoSection(),
          SizedBox(height: 24),

          if (!isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'formatsDisponibles'.tr(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: SonelgazColors.darkText,
                  ),
                ),
                SizedBox(height: 12),

                _buildExportCard(
                  title: 'microsoftExcel'.tr(),
                  description: 'descriptionExcel'.tr(),
                  icon: Icons.table_chart,
                  iconColor: SonelgazColors.successGreen,
                  buttonColor: SonelgazColors.successGreen,
                  onPressed: _exportExcel,
                  isLoading: _isExporting,
                ),
                SizedBox(height: 12),

                _buildExportCard(
                  title: 'fichierPdf'.tr(),
                  description: 'descriptionPdf'.tr(),
                  icon: Icons.picture_as_pdf,
                  iconColor: Color(0xFFEF4444),
                  buttonColor: Color(0xFFEF4444),
                  onPressed: _exportPdf,
                  isLoading: _isExporting,
                ),
                SizedBox(height: 12),

                _buildExportCard(
                  title: 'valeursSeparees'.tr(),
                  description: 'descriptionCSV'.tr(),
                  icon: Icons.text_snippet,
                  iconColor: Color(0xFF8B5CF6),
                  buttonColor: Color(0xFF8B5CF6),
                  onPressed: _exportCsv,
                  isLoading: _isExporting,
                ),
                SizedBox(height: 12),

                _buildExportCard(
                  title: 'formatJSON'.tr(),
                  description: 'descriptionJSON'.tr(),
                  icon: Icons.data_object,
                  iconColor: SonelgazColors.blueSonelgaz,
                  buttonColor: SonelgazColors.blueSonelgaz,
                  onPressed: _exportJson,
                  isLoading: _isExporting,
                ),
              ],
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 40),
                  Icon(Icons.inbox_outlined, size: 48, color: SonelgazColors.lightText),
                  SizedBox(height: 16),
                  Text(
                    'aucunLog'.tr(),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: SonelgazColors.darkText,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'logsAparitront'.tr(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: SonelgazColors.lightText,
                    ),
                  ),
                  SizedBox(height: 40),
                ],
              ),
            ),

          SizedBox(height: 24),
        ],
      ),
    );
  }
}