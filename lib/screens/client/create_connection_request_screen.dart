import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/connection_request.dart';
import '../../services/connection_request_service.dart';

class CreateConnectionRequestScreen extends StatefulWidget {
  const CreateConnectionRequestScreen({Key? key}) : super(key: key);

  @override
  State<CreateConnectionRequestScreen> createState() =>
      _CreateConnectionRequestScreenState();
}

class _CreateConnectionRequestScreenState
    extends State<CreateConnectionRequestScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final _formKey = GlobalKey<FormState>();
  final _service = ConnectionRequestService();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cinCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

 String _serviceType = 'service_electricity';
String _localType = 'local_housing';
  bool _alreadyConnected = false;
  bool _isLoading = false;

  final Map<String, bool> _documents = {
    'doc_id_card': false,
    'doc_property_deed': false,
    'doc_rental_contract': false,
    'doc_building_permit': false,
    'doc_conformity_certificate': false,
    'doc_site_plan': false,
    'doc_other': false,
  };

  // Fichier réellement joint pour chaque document coché
  final Map<String, PlatformFile?> _documentFiles = {
    'doc_id_card': null,
    'doc_property_deed': null,
    'doc_rental_contract': null,
    'doc_building_permit': null,
    'doc_conformity_certificate': null,
    'doc_site_plan': null,
    'doc_other': null,
  };

  final List<String> _serviceTypes = [
    'service_electricity',
    'service_gas',
    'service_both',
  ];
 final List<String> _localTypes = [
    'local_housing',
    'local_commerce',
    'local_industry',
    'local_administration',
  ];

  @override
  void initState() {
    super.initState();
    _prefillUser();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _cinCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _prefillUser() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists || !mounted) return;
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        _nameCtrl.text = data['fullName'] ?? '';
        _phoneCtrl.text = data['phone'] ?? '';
        _addressCtrl.text = data['address'] ?? '';
      });
    } catch (e) {
      print('Erreur préremplissage: $e');
    }
  }

  Future<void> _pickDocumentFile(String key) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true, // nécessaire pour le web (bytes)
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _documentFiles[key] = result.files.first);
    }
  }


Future<void> _submitop() async {
  if (!_formKey.currentState!.validate()) return;

  final selectedDocs = _documents.entries
      .where((e) => e.value)
      .map((e) => e.key)
      .toList();

  if (selectedDocs.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('select_at_least_one_document'.tr()),
        backgroundColor: Colors.red,
      ),
    );
    return;
  }

  setState(() => _isLoading = true);

  // Upload de chaque fichier joint vers Firebase Storage
  // (les documents cochés sans fichier joint sont simplement ignorés)
  final Map<String, String> documentUrls = {};
  for (final key in selectedDocs) {
    final platformFile = _documentFiles[key];
    if (platformFile == null) {
      continue;
    }
    final url = await _service.uploadDocumentFile(
      docKey: key,
      fileName: platformFile.name,
      file: platformFile.path != null ? File(platformFile.path!) : null,
      bytes: platformFile.bytes,
    );
    if (url == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${'upload_failed'.tr()}: ${key.tr()}'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    documentUrls[key] = url;
  }

  final request = ConnectionRequest(
    id: '',
    userId: _auth.currentUser?.uid ?? '',
    fullName: _nameCtrl.text.trim(),
    phone: _phoneCtrl.text.trim(),
    cin: _cinCtrl.text.trim(),
    address: _addressCtrl.text.trim(),
    // On stocke la CLÉ (ex: 'service_electricity'), pas le texte traduit
    serviceType: _serviceType,
    localType: _localType,
    alreadyConnected: _alreadyConnected,
    documents: selectedDocs,
    documentUrls: documentUrls,
    notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    status: 'status_received',
    createdAt: DateTime.now(),
  );

  final id = await _service.createRequest(request);

  if (!mounted) return;
  setState(() => _isLoading = false);

  if (id != null) {
    _resetForm();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('connection_request_sent'.tr()),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pop(context);
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('error_occurred'.tr()),
        backgroundColor: Colors.red,
      ),
    );
  }
}
  
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final selectedDocs = _documents.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    if (selectedDocs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('select_at_least_one_document'.tr()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Vérifie que chaque document coché a bien un fichier joint
    final missingFiles = selectedDocs
        .where((key) => _documentFiles[key] == null)
        .map((key) => key.tr())
        .toList();

    if (missingFiles.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${'missing_documents_warning'.tr()}: ${missingFiles.join(', ')}',
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 4),
        ),
      );
      return; // on bloque l'envoi tant que les fichiers ne sont pas tous joints
    }

    setState(() => _isLoading = true);

    // Upload de chaque fichier joint vers Firebase Storage
    final Map<String, String> documentUrls = {};
    for (final key in selectedDocs) {
      final platformFile = _documentFiles[key]!;
      final url = await _service.uploadDocumentFile(
        docKey: key,
        fileName: platformFile.name,
        file: platformFile.path != null ? File(platformFile.path!) : null,
        bytes: platformFile.bytes,
      );
      if (url == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${'upload_failed'.tr()}: ${key.tr()}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      documentUrls[key] = url;
    }

    final request = ConnectionRequest(
      id: '',
      userId: _auth.currentUser?.uid ?? '',
      fullName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      cin: _cinCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      serviceType: _serviceType,
      localType: _localType,
      alreadyConnected: _alreadyConnected,
      documents: selectedDocs,
      documentUrls: documentUrls,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      status: 'status_received',
      createdAt: DateTime.now(),
    );

    final id = await _service.createRequest(request);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (id != null) {
      _resetForm();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('connection_request_sent'.tr()),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error_occurred'.tr()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
void _resetForm() {
  _formKey.currentState?.reset();
  _cinCtrl.clear();
  _notesCtrl.clear();
  setState(() {
    _serviceType = 'service_electricity';
    _localType = 'local_housing';
    _alreadyConnected = false;
    _documents.updateAll((key, value) => false);
    _documentFiles.updateAll((key, value) => null);
  });
} @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        elevation: 0,
        title: Text('connection_request'.tr()),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'connection_request_title'.tr(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _blueSonelgaz,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'connection_request_subtitle'.tr(),
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 20),

                // ============ INFORMATIONS DU DEMANDEUR ============
                _sectionCard(
                  title: 'applicant_info'.tr(),
                  icon: Icons.person_outline,
                  children: [
                    _textField(
                      controller: _nameCtrl,
                      label: 'full_name'.tr(),
                      icon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      controller: _phoneCtrl,
                      label: 'phone'.tr(),
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      controller: _cinCtrl,
                      label: 'cin_number'.tr(),
                      icon: Icons.credit_card_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(15),
                      ],
                      customValidator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'field_required'.tr();
                        if (!RegExp(r'^\d{15}$').hasMatch(value)) {
                          return 'cin_must_be_15_digits'.tr();
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _textField(
                      controller: _addressCtrl,
                      label: 'address'.tr(),
                      icon: Icons.location_on_outlined,
                      maxLines: 2,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ============ TYPE DE DEMANDE ============
                _sectionCard(
                  title: 'request_type'.tr(),
                  icon: Icons.electrical_services,
                  children: [
                    _dropdown(
                      value: _serviceType,
                      items: _serviceTypes,
                      label: 'service_type'.tr(),
                      icon: Icons.bolt_outlined,
                      onChanged: (v) => setState(() => _serviceType = v!),
                    ),
                    const SizedBox(height: 12),
                    _dropdown(
                      value: _localType,
                      items: _localTypes,
                      label: 'local_type'.tr(),
                      icon: Icons.home_work_outlined,
                      onChanged: (v) => setState(() => _localType = v!),
                    ),
                    const SizedBox(height: 4),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: _blueSonelgaz,
                      title: Text(
                        'already_connected'.tr(),
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        _alreadyConnected
                            ? 'subscription_request_hint'.tr()
                            : 'connection_request_hint'.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      value: _alreadyConnected,
                      onChanged: (v) => setState(() => _alreadyConnected = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ============ DOCUMENTS JOINTS ============
                _sectionCard(
                  title: 'attached_documents'.tr(),
                  icon: Icons.folder_open_outlined,
                  children: _documents.keys.map((key) {
                    final isChecked = _documents[key] ?? false;
                    final file = _documentFiles[key];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: _blueSonelgaz,
                          title: Text(key.tr(),
                              style: const TextStyle(fontSize: 14)),
                          value: isChecked,
                          onChanged: (v) {
                            setState(() {
                              _documents[key] = v ?? false;
                              if (!(v ?? false)) _documentFiles[key] = null;
                            });
                          },
                        ),
                        if (isChecked)
                          Padding(
                            padding:
                                const EdgeInsets.only(left: 32, bottom: 8),
                            child: Row(
                              children: [
                                Icon(
                                  file != null
                                      ? Icons.check_circle
                                      : Icons.warning_amber_rounded,
                                  size: 16,
                                  color: file != null
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    file != null
                                        ? file.name
                                        : 'no_file_attached'.tr(),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: file != null
                                          ? Colors.grey.shade700
                                          : Colors.orange.shade800,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => _pickDocumentFile(key),
                                  icon: const Icon(Icons.attach_file,
                                      size: 16),
                                  label: Text(
                                      file != null ? 'change'.tr() : 'attach'.tr()),
                                  style: TextButton.styleFrom(
                                      foregroundColor: _blueSonelgaz),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // ============ NOTES ============
                _sectionCard(
                  title: 'additional_notes'.tr(),
                  icon: Icons.notes_outlined,
                  children: [
                    _textField(
                      controller: _notesCtrl,
                      label: 'notes_optional'.tr(),
                      icon: Icons.edit_note,
                      maxLines: 3,
                      required: false,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ============ BOUTON ENVOYER ============
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_blueSonelgaz, Color(0xFF0052CC)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: _blueSonelgaz.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _submitop,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Icon(Icons.send, color: Colors.white),
                    label: Text(
                      _isLoading ? 'sending'.tr() : 'submit_request'.tr(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ============ INFO PROCESSUS ============
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _lightBlueBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _blueSonelgaz.withOpacity(0.2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline,
                          color: _blueSonelgaz, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'connection_process_info'.tr(),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============== WIDGETS RÉUTILISABLES ==============
  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _blueSonelgaz.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: _blueSonelgaz, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _blueSonelgaz,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool required = true,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? customValidator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _blueSonelgaz, size: 20),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _blueSonelgaz, width: 1.5),
        ),
      ),
      validator: customValidator ??
          (required
              ? (v) => (v == null || v.trim().isEmpty)
                  ? 'field_required'.tr()
                  : null
              : null),
    );
  }

  Widget _dropdown({
    required String value,
    required List<String> items,
    required String label,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _blueSonelgaz, size: 20),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _blueSonelgaz, width: 1.5),
        ),
      ),
items: items
    .map((e) => DropdownMenuItem(value: e, child: Text(e.tr())))
    .toList(),
      onChanged: onChanged,
    );
  }
}