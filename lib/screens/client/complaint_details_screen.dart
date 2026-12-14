import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/complaint_service.dart';
import '../../models/complaint.dart';
import 'edit_complaint_screen.dart';






String statusLabel(String status) {
  switch (status) {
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

class ComplaintDetailsScreen extends StatefulWidget {
  final Complaint complaint;

  const ComplaintDetailsScreen({
    super.key,
    required this.complaint,
  });

  @override
  State<ComplaintDetailsScreen> createState() => _ComplaintDetailsScreenState();
}

class _ComplaintDetailsScreenState extends State<ComplaintDetailsScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final ComplaintService _complaintService = ComplaintService();

  late Complaint _currentComplaint;
  List<Map<String, dynamic>> _historique = [];
  bool _chargementHistorique = true;
  bool _actionEnCours = false;

  @override
  void initState() {
    super.initState();
    _currentComplaint = widget.complaint;
    _refreshComplaint();
    _chargerHistorique();
  }

  Future<void> _refreshComplaint() async {
    try {
      final complaint =
          await _complaintService.getComplaintDetails(_currentComplaint.id);

      
      if (!mounted) return;

      if (complaint != null) {
        setState(() => _currentComplaint = complaint);
      } else {
        _showSnackBar('loading_error'.tr(), isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('loading_error'.tr(), isError: true);
    }
  }

  Future<void> _chargerHistorique() async {
    setState(() => _chargementHistorique = true);
    final historique =
        await _complaintService.getComplaintHistory(_currentComplaint.id);
    if (!mounted) return;
    setState(() {
      _historique = historique;
      _chargementHistorique = false;
    });
  }

  Future<void> _toutRafraichir() async {
    await _refreshComplaint();
    await _chargerHistorique();
  }

  
  Future<void> _modifier() async {
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditComplaintScreen(complaint: _currentComplaint),
      ),
    );

    if (modifie == true && mounted) {
      await _toutRafraichir();
    }
  }
 void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? _orangeSonelgaz : Colors.green,
      ),
    );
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
bool get _peutSupprimer => _currentComplaint.status == 'Attente';
  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(_currentComplaint.status);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(_currentComplaint.id),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _toutRafraichir,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _toutRafraichir,
          color: _blueSonelgaz,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: statusColor.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'current_status'.tr(),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_getStatusEmoji(_currentComplaint.status)} ${statusLabel(_currentComplaint.status)}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'progress'.tr(),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_currentComplaint.progressPercentage?.toStringAsFixed(0) ?? '0'}%',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: _blueSonelgaz,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (_currentComplaint.progressPercentage ?? 0) / 100,
                    minHeight: 8,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(statusColor),
                  ),
                ),
                const SizedBox(height: 24),

                
                
                
                if (_currentComplaint.isRejected &&
                    _currentComplaint.rejectionReason != null &&
                    _currentComplaint.rejectionReason!.isNotEmpty) ...[
                  _buildBlocMotifRejet(),
                  const SizedBox(height: 24),
                ],

                
                if (_currentComplaint.isPending) ...[
                  _buildBandeauDelai(),
                  const SizedBox(height: 24),
                ],

                
                _buildTitreSection('information'.tr()),
                const SizedBox(height: 16),
                _buildInfoCard('field_number'.tr(), _currentComplaint.id,
                    Icons.confirmation_number),
                const SizedBox(height: 12),
                _buildInfoCard('field_category'.tr(),
                    _currentComplaint.category, Icons.category),
                const SizedBox(height: 12),
                _buildInfoCard(
                  'creation_date'.tr(),
                  _formaterDate(_currentComplaint.createdAt),
                  Icons.calendar_today,
                ),
                const SizedBox(height: 24),

                
                _buildTitreSection('field_description'.tr()),
                const SizedBox(height: 12),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200, width: 1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _currentComplaint.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                
                if (_currentComplaint.attachments.isNotEmpty) ...[
                  _buildTitreSection('attachments'.tr()),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _currentComplaint.attachments
                        .asMap()
                        .entries
                        .map((entry) => _buildChipPieceJointe(entry.key))
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                ],

                
                _buildTitreSection('history_title'.tr()),
                const SizedBox(height: 12),
                _buildHistorique(),
                const SizedBox(height: 12),

                
                if (_currentComplaint.canBeModified || _peutSupprimer)
  _buildBoutonsActions(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  
  Widget _buildTitreSection(String texte) {
    return Text(
      texte,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: _blueSonelgaz,
          ),
    );
  }

  
  Widget _buildBlocMotifRejet() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cancel_outlined, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              Text(
                'rejection_reason_title'.tr(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _currentComplaint.rejectionReason!,
            style: const TextStyle(
                fontSize: 13, color: Colors.black87, height: 1.5),
          ),
        ],
      ),
    );
  }

  
  
  Widget _buildBandeauDelai() {
    final modifiable = _currentComplaint.canBeModified;
    final couleur = modifiable ? _blueSonelgaz : Colors.grey;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: couleur.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(modifiable ? Icons.edit_calendar : Icons.lock_clock,
              color: couleur, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              modifiable
                  ? 'edit_time_remaining'.tr(namedArgs: {
                      'h': '${_currentComplaint.heuresRestantes}',
                      'm': '${_currentComplaint.minutesRestantes}',
                    })
                  : (_currentComplaint.raisonBlocageModification ??
                          'edit_blocked_delay_expired')
                      .tr(),
              style: TextStyle(
                fontSize: 12,
                color: couleur,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  
  
  
  Widget _buildHistorique() {
    if (_chargementHistorique) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(_blueSonelgaz),
          ),
        ),
      );
    }

    if (_historique.isEmpty) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.history_toggle_off, color: Colors.grey.shade400),
              const SizedBox(width: 12),
              Text(
                'history_empty'.tr(),
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _historique.asMap().entries.map((entry) {
        final index = entry.key;
        final event = entry.value;
        final estDernier = index == _historique.length - 1;
        return _buildLigneHistorique(event, estDernier);
      }).toList(),
    );
  }

  
  Widget _buildLigneHistorique(Map<String, dynamic> event, bool estDernier) {
    final action = (event['action'] ?? '').toString();
    final couleur = _couleurAction(action);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: couleur,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: couleur.withValues(alpha: 0.4),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
              if (!estDernier)
                Expanded(
                  child: Container(width: 2, color: Colors.grey.shade300),
                ),
            ],
          ),
          const SizedBox(width: 12),

          
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: estDernier ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _libelleAction(action),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: couleur,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formaterDateHeure(event['timestamp']),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  if (_detailEvenement(event) != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _detailEvenement(event)!,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade800),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  
  String _libelleAction(String action) {
    switch (action) {
      case 'created':
        return 'history_action_created'.tr();
      case 'status_changed':
        return 'history_action_status_changed'.tr();
      case 'updated_by_client':
        return 'history_action_updated'.tr();
      case 'deleted_by_client':
      case 'deleted_by_admin':
        return 'history_action_deleted'.tr();
      default:
        return action;
    }
  }

  Color _couleurAction(String action) {
    switch (action) {
      case 'created':
        return _blueSonelgaz;
      case 'status_changed':
        return _orangeSonelgaz;
      case 'updated_by_client':
        return Colors.teal;
      case 'deleted_by_client':
      case 'deleted_by_admin':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  
  
  String? _detailEvenement(Map<String, dynamic> event) {
    final action = (event['action'] ?? '').toString();

    if (action == 'status_changed') {
      final ancien = event['oldValue']?['status'];
      final nouveau = event['newValue']?['status'];
      if (nouveau != null) {
        if (ancien != null) {
          return '${statusLabel(ancien.toString())} → ${statusLabel(nouveau.toString())}';
        }
        return statusLabel(nouveau.toString());
      }
    }

    if (action == 'created') {
      final categorie = event['newValue']?['category'];
      if (categorie != null) return categorie.toString();
    }

    return null;
  }

  
  Future<void> _retirer() async {
    if (_currentComplaint.status != 'Attente') {
      _showSnackBar('delete_only_when_pending'.tr(), isError: true);
      return;
    }

    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('delete_complaint_title'.tr()),
        content: Text('delete_complaint_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(
              'confirm_delete'.tr(),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirme != true) return;

    setState(() => _actionEnCours = true);
    final result =
        await _complaintService.softDeleteComplaintByClient(_currentComplaint.id);

    if (!mounted) return;
    setState(() => _actionEnCours = false);

    _showSnackBar(
      result['message'] ?? 'error_generic'.tr(),
      isError: result['success'] != true,
    );

    if (result['success'] == true) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      Navigator.pop(context);
    }
  }
  
  Widget _buildBoutonsActions() {
    final peutSupprimer = _currentComplaint.status == 'Attente';

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _actionEnCours ? null : _modifier,
            style: OutlinedButton.styleFrom(
              foregroundColor: _blueSonelgaz,
              side: const BorderSide(color: _blueSonelgaz, width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text('edit'.tr()),
          ),
        ),
        if (peutSupprimer) ...[
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _actionEnCours ? null : _retirer,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _actionEnCours
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline, size: 18),
              label: Text('delete'.tr()),
            ),
          ),
        ],
      ],
    );
  }
   
  Widget _buildChipPieceJointe(int index) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _blueSonelgaz.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _blueSonelgaz.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.attachment, size: 16, color: _blueSonelgaz),
          const SizedBox(width: 6),
          Text(
            'file_n'.tr(namedArgs: {'n': '${index + 1}'}),
            style: const TextStyle(
              fontSize: 12,
              color: _blueSonelgaz,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  
  Widget _buildInfoCard(String label, String value, IconData icon) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _blueSonelgaz.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: _blueSonelgaz, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  
  String _formaterDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formaterDateHeure(dynamic timestamp) {
    DateTime? date;
    if (timestamp != null) {
      try {
        
        date = timestamp.toDate();
      } catch (_) {
        if (timestamp is DateTime) date = timestamp;
      }
    }
    if (date == null) return '';

    return '${_formaterDate(date)} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }
}