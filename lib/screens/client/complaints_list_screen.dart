import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/complaint_service.dart' as complaintService;
import '../../models/complaint.dart';
import 'complaint_details_screen.dart';

class ComplaintsListScreen extends StatefulWidget {
  const ComplaintsListScreen({super.key});

  @override
  State<ComplaintsListScreen> createState() => _ComplaintsListScreenState();
}

class _ComplaintsListScreenState extends State<ComplaintsListScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  late final complaintService.ComplaintService _complaintService;
  final _searchController = TextEditingController();

  String? _selectedStatus;
  String? _selectedCategory;
  List<String> _categories = [];

  final List<String> _statuses = ['Attente', 'En Cours', 'Résolue', 'Rejetée'];

  @override
  void initState() {
    super.initState();
    _complaintService = complaintService.ComplaintService();
    _loadCategories();
    _searchController.addListener(() {
      setState(() {});
    });
  }

  Future<void> _loadCategories() async {
    final categories = await _complaintService.getCategories();
    if (!mounted) return;
    setState(() {
      _categories = categories;
    });
  }

  List<Complaint> _filterComplaints(List<Complaint> allComplaints) {
    final searchQuery = _searchController.text.toLowerCase();

    return allComplaints.where((complaint) {
      final matchesSearch = complaint.id.toLowerCase().contains(searchQuery) ||
          complaint.description.toLowerCase().contains(searchQuery);

      final matchesStatus =
          _selectedStatus == null || complaint.status == _selectedStatus;
      final matchesCategory =
          _selectedCategory == null || complaint.category == _selectedCategory;

      return matchesSearch && matchesStatus && matchesCategory;
    }).toList();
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('my_complaints'.tr()),
        automaticallyImplyLeading: false,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: Column(
          children: [
            
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'search_hint'.tr(),
                  prefixIcon:
                      const Icon(Icons.search_outlined, color: _blueSonelgaz),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _blueSonelgaz, width: 2),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: _blueSonelgaz),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  setState(() {});
                },
              ),
            ),

            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildStatusFilter(),
            ),
            const SizedBox(height: 12),

            if (_categories.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildCategoryFilter(),
              ),
            const SizedBox(height: 16),

            
            Expanded(
              child: StreamBuilder<List<Complaint>>(
                stream: _complaintService.getUserComplaintsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(_blueSonelgaz),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    print('ERREUR STREAM RÉCLAMATIONS: ${snapshot.error}');
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline,
                                size: 64, color: Colors.red.shade300),
                            const SizedBox(height: 16),
                            Text(
                              'loading_error'.tr(),
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final allComplaints = snapshot.data ?? [];
                  final filteredComplaints = _filterComplaints(allComplaints);

                  if (filteredComplaints.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined,
                              size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text(
                            'no_complaint_found'.tr(),
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'create_first_complaint'.tr(),
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredComplaints.length,
                    itemBuilder: (context, index) {
                      final complaint = filteredComplaints[index];
                      return _buildComplaintCard(complaint);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  
  Widget _buildStatusFilter() {
    
    final selectedValue = _selectedStatus ?? '';

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: _styleSegmentedButton(),
          segments: [
            ButtonSegment(
              value: '',
              label: _buildSegmentLabel('📋', 'all_m'.tr(), selectedValue == ''),
            ),
            ..._statuses.map((status) {
              return ButtonSegment(
                value: status,
                label: _buildSegmentLabel(
                  _getStatusEmoji(status),
                  statusLabel(status),
                  selectedValue == status,
                ),
              );
            }),
          ],
          selected: {selectedValue},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              final value = newSelection.first;
              _selectedStatus = value.isEmpty ? null : value;
            });
          },
        ),
      ),
    );
  }

  
  Widget _buildCategoryFilter() {
    final selectedValue = _selectedCategory ?? '';

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: _styleSegmentedButton(),
          segments: [
            ButtonSegment(
              value: '',
              label: _buildSegmentLabel('🗂️', 'all_f'.tr(), selectedValue == ''),
            ),
            ..._categories.map((category) {
              return ButtonSegment(
                value: category,
                label: _buildSegmentLabel(
                    null, category, selectedValue == category),
              );
            }),
          ],
          selected: {selectedValue},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              final value = newSelection.first;
              _selectedCategory = value.isEmpty ? null : value;
            });
          },
        ),
      ),
    );
  }

  
  
  ButtonStyle _styleSegmentedButton() {
    return ButtonStyle(
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      backgroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? _lightBlueBg
            : Colors.white,
      ),
      side: WidgetStateProperty.resolveWith<BorderSide?>(
        (states) => states.contains(WidgetState.selected)
            ? const BorderSide(color: _blueSonelgaz, width: 1.5)
            : BorderSide(color: Colors.grey.shade300),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? _blueSonelgaz
            : Colors.grey,
      ),
      overlayColor: WidgetStateProperty.all(
        _blueSonelgaz.withValues(alpha: 0.08),
      ),
    );
  }

  
  Widget _buildSegmentLabel(String? emoji, String text, bool isSelected) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (emoji != null) ...[
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildComplaintCard(Complaint complaint) {
    final statusColor = _getStatusColor(complaint.status);
    final emoji = _getStatusEmoji(complaint.status);

    return GestureDetector(
      onTap: () {
        
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ComplaintDetailsScreen(complaint: complaint),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            complaint.id,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _blueSonelgaz,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            complaint.category,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '$emoji ${statusLabel(complaint.status)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                
                Text(
                  complaint.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),

                
                
                
                if (complaint.canBeModified) ...[
                  Row(
                    children: [
                      const Icon(Icons.edit_calendar,
                          size: 13, color: _blueSonelgaz),
                      const SizedBox(width: 4),
                      Text(
                        'edit_time_remaining'.tr(namedArgs: {
                          'h': '${complaint.heuresRestantes}',
                          'm': '${complaint.minutesRestantes}',
                        }),
                        style: const TextStyle(
                          fontSize: 10,
                          color: _blueSonelgaz,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],

                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      complaint.displayDate,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: 80,
                          height: 4,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: (complaint.progressPercentage ?? 0) / 100,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation(statusColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${complaint.progressPercentage?.toStringAsFixed(0) ?? '0'}%',
                          style: TextStyle(
                            fontSize: 11,
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}