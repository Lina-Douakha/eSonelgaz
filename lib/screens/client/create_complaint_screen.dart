import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/complaint_service.dart';

class CreateComplaintScreen extends StatefulWidget {
  const CreateComplaintScreen({Key? key}) : super(key: key);

  @override
  State<CreateComplaintScreen> createState() => _CreateComplaintScreenState();
}

class _CreateComplaintScreenState extends State<CreateComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  String? _selectedCategory;
  List<String> _attachments = [];
  List<String> _categories = [];
  bool _isLoading = false;

  final ComplaintService _complaintService = ComplaintService();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories = await _complaintService.getCategories();
    setState(() {
      _categories = categories;
      if (categories.isNotEmpty) {
        _selectedCategory = categories[0];
      }
    });
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        setState(() {
          _attachments.add(pickedFile.path);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('image_added'.tr()),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error_with_msg'.tr(namedArgs: {'msg': '$e'})),
          backgroundColor: _orangeSonelgaz,
        ),
      );
    }
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('select_category'.tr()),
          backgroundColor: _orangeSonelgaz,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await _complaintService.createComplaint(
        category: _selectedCategory!,
        description: _descriptionController.text.trim(),
        attachments: _attachments,
      );

      setState(() => _isLoading = false);

      if (!mounted) return;

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'complaint_created'.tr(namedArgs: {'id': '${result['complaintId']}'}),
            ),
            backgroundColor: Colors.green,
          ),
        );

        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          _formKey.currentState!.reset();
          _descriptionController.clear();
          setState(() {
            _attachments.clear();
            _selectedCategory = _categories.isNotEmpty ? _categories[0] : null;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('form_reset'.tr()),
              duration: Duration(seconds: 1),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'error_generic'.tr()),
            backgroundColor: _orangeSonelgaz,
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error_with_msg'.tr(namedArgs: {'msg': '$e'})),
          backgroundColor: _orangeSonelgaz,
        ),
      );
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: false,
     appBar: AppBar(
  backgroundColor: _blueSonelgaz,
  foregroundColor: Colors.white,
  elevation: 0,
  title: Text('new_complaint'.tr()),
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
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                 
Text(
  'category_required'.tr(),
  style: Theme.of(context).textTheme.titleSmall?.copyWith(
    fontWeight: FontWeight.w600,
    color: _blueSonelgaz,
  ),
),
const SizedBox(height: 12),
Wrap(
  spacing: 8,
  runSpacing: 8,
  children: _categories.map((String category) {
    final isSelected = _selectedCategory == category;
    return FilterChip(
      label: Text(category),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedCategory = category);
      },
      selectedColor: _blueSonelgaz.withOpacity(0.2),
      side: BorderSide(
        color: isSelected ? _blueSonelgaz : Colors.grey.shade300,
        width: isSelected ? 2 : 1.5,
      ),
      labelStyle: TextStyle(
        color: isSelected ? _blueSonelgaz : Colors.black87,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
      backgroundColor: Colors.white,
      showCheckmark: false,
    );
  }).toList(),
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
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(top: 12, left: 12),
                        child: Icon(
                          Icons.description_outlined,
                          color: _blueSonelgaz,
                          size: 24,
                        ),
                      ),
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
                      if (value?.isEmpty ?? true) {
                        return 'err_desc_required'.tr();
                      }
                      if (value!.length < 10) {
                        return 'err_desc_min'.tr();
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  
                  

                  
                  if (_attachments.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'files_added'.tr(namedArgs: {'n': '${_attachments.length}'}),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _attachments.asMap().entries.map((entry) {
                            final index = entry.key;
                            return Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                              decoration: BoxDecoration(
                                color: _blueSonelgaz.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _blueSonelgaz.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.attachment,
                                    size: 16,
                                    color: _blueSonelgaz,
                                  ),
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
                                    onTap: () {
                                      setState(
                                        () => _attachments.removeAt(index),
                                      );
                                    },
                                    child: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: _blueSonelgaz,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),

                  
                  Container(
                    width: double.infinity,
decoration: BoxDecoration(
  color: _blueSonelgaz,
  borderRadius: BorderRadius.circular(12),
  boxShadow: [
    BoxShadow(
      color: _blueSonelgaz.withOpacity(0.3),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ],
),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submitComplaint,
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
                              'submit_complaint'.tr(),
                              style: TextStyle(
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
}