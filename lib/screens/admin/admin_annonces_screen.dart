import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/announcement.dart';
import '../../services/announcement_service.dart';













class AdminAnnoncesScreen extends StatefulWidget {
  const AdminAnnoncesScreen({Key? key}) : super(key: key);

  @override
  State<AdminAnnoncesScreen> createState() => _AdminAnnoncesScreenState();
}

class _AdminAnnoncesScreenState extends State<AdminAnnoncesScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final AnnouncementService _service = AnnouncementService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _statusFilter = 'Toutes';
  
  
  
  bool _showDeleted = false;

  static const List<String> _statuts = [
    'Toutes',
    'Brouillon',
    'Publiée',
    'Archivée',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Announcement> _applyFilters(List<Announcement> all) {
    Iterable<Announcement> result = all;

    if (!_showDeleted) {
      result = result.where((a) => !a.isDeleted);
    }

    if (_statusFilter != 'Toutes') {
      result = result.where((a) => a.status == _statusFilter);
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((a) =>
          a.title.toLowerCase().contains(q) ||
          a.category.toLowerCase().contains(q) ||
          a.content.toLowerCase().contains(q));
    }

    return result.toList();
  }

  Map<String, int> _countByStatus(List<Announcement> all) {
    
    
    final active = all.where((a) => !a.isDeleted).toList();
    return {
      'Toutes': active.length,
      'Brouillon': active.where((a) => a.status == 'Brouillon').length,
      'Publiée': active.where((a) => a.status == 'Publiée').length,
      'Archivée': active.where((a) => a.status == 'Archivée').length,
    };
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Brouillon':
        return Colors.grey;
      case 'Publiée':
        return Colors.green;
      case 'Archivée':
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }

  String _getStatusEmoji(String status) {
    switch (status) {
      case 'Brouillon':
        return '📝';
      case 'Publiée':
        return '📢';
      case 'Archivée':
        return '🗄️';
      default:
        return '📋';
    }
  }

  
  
  
  
  String _statusLabel(String status) {
    switch (status) {
      case 'Toutes':
        return 'status_all'.tr();
      case 'Brouillon':
        return 'status_draft'.tr();
      case 'Publiée':
        return 'status_published'.tr();
      case 'Archivée':
        return 'status_archived'.tr();
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     
     appBar: AppBar(
  backgroundColor: _blueSonelgaz,
  foregroundColor: Colors.white,
  elevation: 0,
  title: Text('annonces_title'.tr()),
  leading: IconButton(
    icon: const Icon(Icons.arrow_back),
    tooltip: 'back'.tr(),
    onPressed: () => Navigator.pop(context),
  ),
),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _orangeSonelgaz,
        onPressed: () => _openAnnonceDetail(null),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: StreamBuilder<List<Announcement>>(
          stream: _service.getAllAnnouncementsStream(),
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
                if (_showDeleted)
                  Container(
                    width: double.infinity,
                    color: Colors.red.shade50,
                    padding:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    child: Text(
                      'showing_deleted_banner'.tr(),
                      style: TextStyle(
                          fontSize: 12, color: Colors.red.shade700),
                    ),
                  ),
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
                              child: _buildAnnonceCard(filtered[index]),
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
          Icon(Icons.campaign_outlined, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'no_match'.tr(),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  
  Widget _buildAnnonceCard(Announcement annonce) {
    final statusColor = _getStatusColor(annonce.status);
    final emoji = _getStatusEmoji(annonce.status);

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withOpacity(0.3), width: 1),
      ),
      child: Text(
        '$emoji ${_statusLabel(annonce.status)}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: statusColor,
        ),
      ),
    );

    return GestureDetector(
      onTap: () => _openAnnonceDetail(annonce),
      child: Container(
        decoration: BoxDecoration(
          color: annonce.isDeleted ? Colors.grey.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: annonce.isDeleted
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
                          annonce.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _blueSonelgaz,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (annonce.isDeleted) ...[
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
              annonce.displayExpiryDate != null
                  ? '${annonce.category} · ${annonce.displayDate} · ${'expires_on'.tr(args: [annonce.displayExpiryDate!])}'
                  : '${annonce.category} · ${annonce.displayDate}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              annonce.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  
  
  void _openAnnonceDetail(Announcement? annonce) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AnnonceDetailSheet(
        annonce: annonce,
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




class _AnnonceDetailSheet extends StatefulWidget {
  final Announcement? annonce;
  final AnnouncementService service;
  final Color blueSonelgaz;
  final Color orangeSonelgaz;
  final Color Function(String) getStatusColor;
  final String Function(String) getStatusEmoji;
  final String Function(String) getStatusLabel;

  const _AnnonceDetailSheet({
    required this.annonce,
    required this.service,
    required this.blueSonelgaz,
    required this.orangeSonelgaz,
    required this.getStatusColor,
    required this.getStatusEmoji,
    required this.getStatusLabel,
  });

  @override
  State<_AnnonceDetailSheet> createState() => _AnnonceDetailSheetState();
}

class _AnnonceDetailSheetState extends State<_AnnonceDetailSheet> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late String _selectedCategory;
  late String _selectedStatus;
  
  
  String _initialStatus = 'Brouillon';
  DateTime? _expiryDate;
  bool _saving = false;
  
  
  String? _titleError;
  String? _contentError;

  static const List<String> _categories = [
    'Information',
    'Maintenance',
    'Panne',
    'Urgence',
  ];
  static const List<String> _statuts = ['Brouillon', 'Publiée', 'Archivée'];

  bool get _isNew => widget.annonce == null;
  bool get _isDeleted => widget.annonce?.isDeleted ?? false;
  bool get _isReadOnly => _isDeleted; 

  @override
  void initState() {
    super.initState();
    final a = widget.annonce;
    _titleController = TextEditingController(text: a?.title ?? '');
    _contentController = TextEditingController(text: a?.content ?? '');
    _selectedCategory = a?.category ?? _categories.first;
    _selectedStatus = a?.status ?? 'Brouillon';
    _expiryDate = a?.expiryDate;
    _titleError = null;
    _contentError = null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  bool _validateForm() {
    setState(() {
      _titleError = null;
      _contentError = null;
    });

    bool isValid = true;

    if (_titleController.text.trim().isEmpty) {
      setState(() => _titleError = 'annonce_fields_required'.tr());
      isValid = false;
    }

    if (_contentController.text.trim().isEmpty) {
      setState(() => _contentError = 'annonce_fields_required'.tr());
      isValid = false;
    }

    return isValid;
  }

  Future<void> _save() async {
    if (!_validateForm()) {
      return;
    }

    setState(() => _saving = true);

    bool ok;
    if (_isNew) {
      ok = await widget.service.createAnnouncement(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        category: _selectedCategory,
        expiryDate: _expiryDate,
        createdBy: FirebaseAuth.instance.currentUser?.uid ?? '',
        initialStatus: _initialStatus,
      );
    } else {
      ok = await widget.service.updateAnnouncement(
        id: widget.annonce!.id,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        category: _selectedCategory,
        expiryDate: _expiryDate,
      );
      if (ok && _selectedStatus != widget.annonce!.status) {
        ok = await widget.service.updateStatus(
          id: widget.annonce!.id,
          newStatus: _selectedStatus,
        );
      }
    }

    if (!mounted) return;
    setState(() => _saving = false);

    showDialog(
      context: context,
      barrierDismissible: !ok,
      builder: (context) => _buildResultDialog(ok),
    );

    if (ok) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) Navigator.pop(context);
      });
    }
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

    final ok = await widget.service.deleteAnnouncement(widget.annonce!.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'remove_success'.tr() : 'remove_failure'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );

    if (ok) Navigator.pop(context);
  }

  Future<void> _restore() async {
    setState(() => _saving = true);
    final ok = await widget.service.restoreAnnouncement(widget.annonce!.id);
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'restore_success'.tr() : 'restore_failure'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );

    if (ok) Navigator.pop(context);
  }

  Widget _buildResultDialog(bool success) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: success
                      ? [Colors.green.shade400, Colors.green.shade600]
                      : [Colors.red.shade400, Colors.red.shade600],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                children: [
                  Icon(
                    success ? Icons.check_circle : Icons.error_outline,
                    size: 48,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    success ? 'success'.tr() : 'error'.tr(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    success ? 'update_success'.tr() : 'update_failure'.tr(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  Text(
                    'annonce_title_label'.tr(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      _titleController.text.trim(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  Text(
                    'annonce_content_label'.tr(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      _contentController.text.trim(),
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'category'.tr(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: Text(
                                _selectedCategory,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blue.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'status'.tr(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 12),
                              decoration: BoxDecoration(
                                color: widget
                                    .getStatusColor(_selectedStatus)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: widget
                                      .getStatusColor(_selectedStatus)
                                      .withOpacity(0.3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.getStatusEmoji(_selectedStatus),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      widget.getStatusLabel(_selectedStatus),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: widget
                                            .getStatusColor(_selectedStatus),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_expiryDate != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'expiry_date_label'.tr(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today,
                              size: 14, color: Colors.orange.shade700),
                          const SizedBox(width: 8),
                          Text(
                            '${_expiryDate!.day.toString().padLeft(2, '0')}/${_expiryDate!.month.toString().padLeft(2, '0')}/${_expiryDate!.year}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: success ? Colors.green : Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'ok'.tr(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.annonce;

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
                      _isNew ? 'new_annonce'.tr() : a!.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: widget.blueSonelgaz,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!_isNew)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: widget.getStatusColor(a!.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${widget.getStatusEmoji(a.status)} ${widget.getStatusLabel(a.status)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: widget.getStatusColor(a.status),
                        ),
                      ),
                    ),
                ],
              ),
              if (!_isNew) ...[
                const SizedBox(height: 4),
                Text(
                  'filed_on'.tr(args: [a!.displayDate]),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
              if (_isDeleted) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 18, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'deleted_notice'.tr(),
                          style: TextStyle(
                              fontSize: 12, color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 32),

              
              if (_isNew) ...[
                Text(
                  'initial_status_label'.tr(),
                  style:
                      const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['Brouillon', 'Publiée'].map((s) {
                    final isSelected = _initialStatus == s;
                    final color = widget.getStatusColor(s);
                    return ChoiceChip(
                      label: Text(
                          '${widget.getStatusEmoji(s)} ${widget.getStatusLabel(s)}'),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _initialStatus = s),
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
                const SizedBox(height: 16),
              ],

              
              Text(
                'annonce_title_label'.tr(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                readOnly: _isReadOnly,
                onChanged: (_) {
                  if (_titleError != null) {
                    setState(() => _titleError = null);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'annonce_title_hint'.tr(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: _titleError != null ? Colors.red : Colors.grey.shade300,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: _titleError != null ? Colors.red : Colors.grey.shade300,
                      width: _titleError != null ? 2 : 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: _titleError != null ? Colors.red : widget.blueSonelgaz,
                      width: 2,
                    ),
                  ),
                  errorText: _titleError,
                  errorStyle: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    height: 0.8,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                ),
              ),
              const SizedBox(height: 16),

              
              Text(
                'annonce_content_label'.tr(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _contentController,
                maxLines: 5,
                readOnly: _isReadOnly,
                onChanged: (_) {
                  if (_contentError != null) {
                    setState(() => _contentError = null);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'annonce_content_hint'.tr(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: _contentError != null ? Colors.red : Colors.grey.shade300,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: _contentError != null ? Colors.red : Colors.grey.shade300,
                      width: _contentError != null ? 2 : 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: _contentError != null ? Colors.red : widget.blueSonelgaz,
                      width: 2,
                    ),
                  ),
                  errorText: _contentError,
                  errorStyle: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    height: 0.8,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                ),
              ),
              const SizedBox(height: 16),

              
              Text(
                'category'.tr(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: _isReadOnly
                        ? null
                        : (_) => setState(() => _selectedCategory = cat),
                    selectedColor: widget.blueSonelgaz,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                    side: BorderSide(
                      color: isSelected
                          ? widget.blueSonelgaz
                          : Colors.grey.shade300,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              
              Text(
                'expiry_date_label'.tr(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _isReadOnly ? null : _pickExpiryDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today,
                          size: 16, color: widget.blueSonelgaz),
                      const SizedBox(width: 8),
                      Text(
                        _expiryDate == null
                            ? 'no_expiry_date'.tr()
                            : '${_expiryDate!.day.toString().padLeft(2, '0')}/${_expiryDate!.month.toString().padLeft(2, '0')}/${_expiryDate!.year}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const Spacer(),
                      if (_expiryDate != null && !_isReadOnly)
                        IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => setState(() => _expiryDate = null),
                        ),
                    ],
                  ),
                ),
              ),

              
              if (!_isNew && !_isDeleted) ...[
                const SizedBox(height: 20),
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
              ],

              const SizedBox(height: 20),

              
              if (!_isDeleted)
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
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : Text(_isNew ? 'publish'.tr() : 'save'.tr()),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _restore,
                    icon: const Icon(Icons.restore, color: Colors.white),
                    label: Text(_saving ? '...' : 'restore_annonce'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

              if (!_isNew && !_isDeleted) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _confirmDelete,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: Text('remove_annonce'.tr(),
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
              ],
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}