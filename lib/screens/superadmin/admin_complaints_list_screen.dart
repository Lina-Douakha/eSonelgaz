import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/complaint.dart';
import '../../services/complaint_service.dart';









class AdminComplaintsListScreen extends StatefulWidget {
  const AdminComplaintsListScreen({Key? key}) : super(key: key);

  @override
  State<AdminComplaintsListScreen> createState() =>
      _AdminComplaintsListScreenState();
}

class _AdminComplaintsListScreenState
    extends State<AdminComplaintsListScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final ComplaintService _service = ComplaintService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _statusFilter = 'Toutes';

  static const List<String> _statuts = [
    'Toutes',
    'Attente',
    'En Cours',
    'Résolue',
    'Rejetée',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Complaint> _applyFilters(List<Complaint> all) {
    Iterable<Complaint> result = all;

    if (_statusFilter != 'Toutes') {
      result = result.where((c) => c.status == _statusFilter);
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((c) =>
          c.id.toLowerCase().contains(q) ||
          c.category.toLowerCase().contains(q) ||
          c.description.toLowerCase().contains(q));
    }

    return result.toList();
  }

  Map<String, int> _countByStatus(List<Complaint> all) {
    return {
      'Toutes': all.length,
      'Attente': all.where((c) => c.status == 'Attente').length,
      'En Cours': all.where((c) => c.status == 'En Cours').length,
      'Résolue': all.where((c) => c.status == 'Résolue').length,
      'Rejetée': all.where((c) => c.status == 'Rejetée').length,
    };
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Attente':
        return Colors.amber;
      case 'En Cours':
        return Colors.blue;
      case 'Résolue':
        return Colors.green;
      case 'Rejetée':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusEmoji(String status) {
    switch (status) {
      case 'Attente':
        return '⏳';
      case 'En Cours':
        return '🔄';
      case 'Résolue':
        return '✅';
      case 'Rejetée':
        return '❌';
      default:
        return '📋';
    }
  }

  
  
  
  
  String _statusLabel(String status) {
    switch (status) {
      case 'Toutes':
        return 'status_all'.tr();
      case 'Attente':
        return 'status_pending'.tr();
      case 'En Cours':
        return 'status_in_progress'.tr();
      case 'Résolue':
        return 'status_resolved'.tr();
      case 'Rejetée':
        return 'status_rejected'.tr();
      default:
        return status;
    }
  }
//test
  @override
  Widget build(BuildContext context) {
    return Scaffold(
    appBar: AppBar(
  backgroundColor: _blueSonelgaz,
  foregroundColor: Colors.white,
  elevation: 0,
  title: Text('title'.tr()),
  automaticallyImplyLeading: false,
  leading: IconButton(
    icon: const Icon(Icons.arrow_back),
    tooltip: 'back'.tr(),
    onPressed: () => Navigator.pop(context),
  ),
),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: StreamBuilder<List<Complaint>>(
          stream: _service.getAllComplaintsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(_blueSonelgaz),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'load_error'.tr(),
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              );
            }

            final all = snapshot.data ?? [];
            final counts = _countByStatus(all);
            final filtered = _applyFilters(all);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: _buildSearchBar(),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildStatusChips(counts),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmptyState()
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildComplaintCard(filtered[index]),
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'search_hint'.tr(),
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
          prefixIcon: const Icon(Icons.search, color: _blueSonelgaz),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
      ),
    );
  }

  
  Widget _buildStatusChips(Map<String, int> counts) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _statuts.map((statut) {
          final isSelected = _statusFilter == statut;
          final color =
              statut == 'Toutes' ? _blueSonelgaz : _getStatusColor(statut);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('${_statusLabel(statut)} (${counts[statut] ?? 0})'),
              selected: isSelected,
              onSelected: (_) => setState(() => _statusFilter = statut),
              selectedColor: color,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
              side: BorderSide(
                color: isSelected ? color : Colors.grey.shade300,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'no_match'.tr(),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  
  Widget _buildComplaintCard(Complaint complaint) {
    final statusColor = _getStatusColor(complaint.status);
    final emoji = _getStatusEmoji(complaint.status);

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withOpacity(0.3), width: 1),
      ),
      child: Text(
        '$emoji ${_statusLabel(complaint.status)}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: statusColor,
        ),
      ),
    );

    final progressBar = complaint.status == 'En Cours'
        ? Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (complaint.progressInt.clamp(0, 100)) / 100,
                minHeight: 5,
                backgroundColor: Colors.grey.shade200,
                valueColor: const AlwaysStoppedAnimation(_blueSonelgaz),
              ),
            ),
          )
        : const SizedBox.shrink();

    return GestureDetector(
      onTap: () => _openComplaintDetail(complaint),
      child: Container(
        decoration: BoxDecoration(
          color: complaint.isDeleted ? Colors.grey.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: complaint.isDeleted
                ? Colors.grey.shade300
                : Colors.grey.shade200,
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          complaint.id,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _blueSonelgaz,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (complaint.isDeleted) ...[
                        const SizedBox(width: 6),
                        Text(
                          'deleted_tag'.tr(),
                          style: const TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
                badge,
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${complaint.category} · ${complaint.displayDate}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              complaint.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            progressBar,
          ],
        ),
      ),
    );
  }

  
  void _openComplaintDetail(Complaint complaint) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ComplaintDetailSheet(
        complaint: complaint,
        service: _service,
        blueSonelgaz: _blueSonelgaz,
        orangeSonelgaz: _orangeSonelgaz,
        getStatusColor: _getStatusColor,
        getStatusEmoji: _getStatusEmoji,
        getStatusLabel: _statusLabel,
      ),
    );
  }
}





class _ComplaintDetailSheet extends StatefulWidget {
  final Complaint complaint;
  final ComplaintService service;
  final Color blueSonelgaz;
  final Color orangeSonelgaz;
  final Color Function(String) getStatusColor;
  final String Function(String) getStatusEmoji;
  final String Function(String) getStatusLabel;

  const _ComplaintDetailSheet({
    required this.complaint,
    required this.service,
    required this.blueSonelgaz,
    required this.orangeSonelgaz,
    required this.getStatusColor,
    required this.getStatusEmoji,
    required this.getStatusLabel,
  });

  @override
  State<_ComplaintDetailSheet> createState() => _ComplaintDetailSheetState();
}

class _ComplaintDetailSheetState extends State<_ComplaintDetailSheet> {
  late String _selectedStatus;
  late TextEditingController _rejectionController;
  late double _progress;
  bool _saving = false;
  bool _showHistory = false;

  static const List<String> _statuts = ['Attente', 'En Cours', 'Résolue', 'Rejetée'];

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.complaint.status;
    _rejectionController =
        TextEditingController(text: widget.complaint.rejectionReason ?? '');
    _progress = (widget.complaint.progressPercentage ?? 50).clamp(1, 99);
  }

  @override
  void dispose() {
    _rejectionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_selectedStatus == 'Rejetée' && _rejectionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('rejection_reason_required'.tr()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final ok = await widget.service.updateComplaintStatus(
      complaintId: widget.complaint.id,
      newStatus: _selectedStatus,
      rejectionReason:
          _selectedStatus == 'Rejetée' ? _rejectionController.text.trim() : null,
    );

    
    
    if (ok && _selectedStatus == 'En Cours') {
      await widget.service.updateComplaintProgress(
        complaintId: widget.complaint.id,
        progressPercentage: _progress,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'update_success'.tr()
            : 'update_failure'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );

    if (ok) Navigator.pop(context);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('remove_dialog_title'.tr()),
        content: Text('remove_dialog_content'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr(),
                style: TextStyle(color: widget.blueSonelgaz)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('remove'.tr(),
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final ok = await widget.service.deleteComplaint(widget.complaint.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'remove_success'.tr()
            : 'remove_failure'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );

    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.complaint;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      c.id,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: widget.blueSonelgaz,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: widget.getStatusColor(c.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${widget.getStatusEmoji(c.status)} ${widget.getStatusLabel(c.status)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: widget.getStatusColor(c.status),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'filed_on'.tr(args: [c.displayDate]),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              _infoRow('category'.tr(), c.category),
              _infoRow('client_uid'.tr(), c.userId),
              if (c.assignedTo != null)
                _infoRow('assigned_to'.tr(), c.assignedTo!),
              if (c.attachments.isNotEmpty)
                _infoRow('attachments'.tr(),
                    '${c.attachments.length}'),
              const SizedBox(height: 8),
              Text(
                'description'.tr(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                c.description,
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const Divider(height: 32),

              
              Text(
                'change_status'.tr(),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _statuts.map((s) {
                  final isSelected = _selectedStatus == s;
                  final color = widget.getStatusColor(s);
                  return ChoiceChip(
                    label: Text(
                        '${widget.getStatusEmoji(s)} ${widget.getStatusLabel(s)}'),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedStatus = s),
                    selectedColor: color,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                    side: BorderSide(
                        color: isSelected ? color : Colors.grey.shade300),
                  );
                }).toList(),
              ),

              
              if (_selectedStatus == 'Rejetée') ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _rejectionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'rejection_reason_label'.tr(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],

              
              if (_selectedStatus == 'En Cours') ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'progress'.tr(),
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${_progress.round()}%',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: widget.blueSonelgaz,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _progress,
                  min: 1,
                  max: 99,
                  divisions: 98,
                  activeColor: widget.blueSonelgaz,
                  onChanged: (v) => setState(() => _progress = v),
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.blueSonelgaz,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text('save'.tr()),
                ),
              ),
              const SizedBox(height: 10),

              if (!c.isDeleted)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _confirmDelete,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: Text('remove_complaint'.tr(),
                        style: const TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 20),
              const Divider(),
              InkWell(
                onTap: () => setState(() => _showHistory = !_showHistory),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'history'.tr(),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      Icon(_showHistory
                          ? Icons.expand_less
                          : Icons.expand_more),
                    ],
                  ),
                ),
              ),
              if (_showHistory) _buildHistory(c.id),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistory(String complaintId) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: widget.service.getComplaintHistory(complaintId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        final entries = snapshot.data ?? [];
        if (entries.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'no_history'.tr(),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          );
        }

        return Column(
          children: entries.map((entry) {
            final action = entry['action']?.toString() ?? '';
            final role = entry['userRole']?.toString() ?? '';
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.circle, size: 6, color: widget.blueSonelgaz),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$action ($role)',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}