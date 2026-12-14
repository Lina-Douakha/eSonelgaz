import 'dart:async';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/complaint_service.dart';
import '../../models/complaint.dart';






class EditComplaintScreen extends StatefulWidget {
  final Complaint complaint;

  const EditComplaintScreen({
    super.key,
    required this.complaint,
  });

  @override
  State<EditComplaintScreen> createState() => _EditComplaintScreenState();
}

class _EditComplaintScreenState extends State<EditComplaintScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descriptionController;

  final ComplaintService _complaintService = ComplaintService();
  final ImagePicker _imagePicker = ImagePicker();

  String? _selectedCategory;
  late List<String> _attachments;
  List<String> _categories = [];
  bool _isLoading = false;

  
  Timer? _timerCompteARebours;

  @override
  void initState() {
    super.initState();
    _descriptionController =
        TextEditingController(text: widget.complaint.description);
    _selectedCategory = widget.complaint.category;
    _attachments = List<String>.from(widget.complaint.attachments);
    _loadCategories();

    _timerCompteARebours = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (!mounted) return;
        setState(() {});

        
        
        if (widget.complaint.delaiDepasse) {
          _timerCompteARebours?.cancel();
          if (mounted) {
            _showSnackBar('edit_blocked_delay_expired'.tr(), isError: true);
            Navigator.pop(context, false);
          }
        }
      },
    );
  }

  Future<void> _loadCategories() async {
    final categories = await _complaintService.getCategories();
    if (!mounted) return;
    setState(() {
      _categories = categories;
      
      
      if (_selectedCategory != null &&
          !_categories.contains(_selectedCategory)) {
        _categories = [..._categories, _selectedCategory!];
      }
    });
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null && mounted) {
        setState(() => _attachments.add(pickedFile.path));
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('error_with_msg'.tr(namedArgs: {'msg': '$e'}), isError: true);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      _showSnackBar('select_category'.tr(), isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final result = await _complaintService.updateComplaintByClient(
      complaintId: widget.complaint.id,
      category: _selectedCategory!,
      description: _descriptionController.text.trim(),
      attachments: _attachments,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    _showSnackBar(
      result['message'] ?? 'error_generic'.tr(),
      isError: result['success'] != true,
    );

    if (result['success'] == true) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      
      Navigator.pop(context, true);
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

  @override
  void dispose() {
    _timerCompteARebours?.cancel();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('edit_complaint_title'.tr()),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildBanniereDelai(),
                  const SizedBox(height: 24),

                  
                  Text(
                    'category_required'.tr(),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: _blueSonelgaz,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      border:
                          Border.all(color: Colors.grey.shade300, width: 1.5),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white,
                    ),
                    child: DropdownButton<String>(
                      value: _selectedCategory,
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      onChanged: (String? value) {
                        setState(() => _selectedCategory = value);
                      },
                      items: _categories.map((String category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(category),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  
                  Text(
                    'description_required'.tr(),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: _blueSonelgaz,
                        ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 6,
                    decoration: InputDecoration(
                      hintText: 'description_hint'.tr(),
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
                        borderSide:
                            const BorderSide(color: _blueSonelgaz, width: 2),
                      ),
                    ),
                    validator: (value) {
                      if (value?.trim().isEmpty ?? true) {
                        return 'err_desc_required'.tr();
                      }
                      if (value!.trim().length < 10) {
                        return 'err_desc_min'.tr();
                      }
                      return null;
                    },
                  ),
                 
                  const SizedBox(height: 12),
                  if (_attachments.isNotEmpty) _buildListePiecesJointes(),
                  const SizedBox(height: 24),

                  
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_blueSonelgaz, _blueSonelgaz],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              'save_changes'.tr(),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  
  
  Widget _buildBanniereDelai() {
    final heures = widget.complaint.heuresRestantes;
    final minutes = widget.complaint.minutesRestantes;
    final urgent = heures < 6;
    final couleur = urgent ? _orangeSonelgaz : _blueSonelgaz;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: couleur.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(urgent ? Icons.timer : Icons.info_outline, color: couleur),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'edit_time_remaining'.tr(namedArgs: {
                    'h': '$heures',
                    'm': '$minutes',
                  }),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: couleur,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'edit_delay_explanation'.tr(),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListePiecesJointes() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _attachments.asMap().entries.map((entry) {
        final index = entry.key;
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
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _attachments.removeAt(index)),
                child: const Icon(Icons.close, size: 16, color: _blueSonelgaz),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}