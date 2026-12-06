import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/item_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/campus_motion.dart';
import 'report_draft_session.dart';
import 'report_item_fields.dart';
import 'report_form_sections.dart';
import 'report_photo_field.dart';
import 'report_type_picker.dart';
import 'report_verification_fields.dart';

/// Screen where users fill out a form to report a lost or found item.
///
/// Fields: type (lost/found), title, description, category dropdown,
/// campus landmark, room/floor details, custody location (for found items),
/// verification question (for found items), date picker, and photo upload.
class ReportItemScreen extends StatefulWidget {
  const ReportItemScreen({super.key});

  @override
  State<ReportItemScreen> createState() => _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _specificLocationController = TextEditingController();
  final _verificationQuestionController = TextEditingController();
  final _verification = ReportVerificationInput();

  List<TextEditingController> get _draftControllers => [
    _titleController,
    _descriptionController,
    _specificLocationController,
  ];

  List<TextEditingController> get _allControllers => [
    ..._draftControllers,
    _verificationQuestionController,
    ..._verification.controllers,
  ];

  /// Extra protection applies to found money and wallets/bags.
  bool get _needsSecurity =>
      _type == 'found' &&
      (_category == 'Money' || _category == 'Bags / Wallets');

  String? _type;
  bool _choosingType = true;
  String? _category; // selected category
  String? _campusLocation; // selected campus location
  String? _custodyLocation; // where surrendered (e.g. Guard Post)
  DateTime _date = DateTime.now(); // default to today
  Uint8List? _selectedImageBytes;
  String? _errorMessage;

  ReportDraftSession? _draft;
  bool _checkedDraft = false;
  bool _loadingDraft = false;
  final _savedDrafts = <String, Map<String, dynamic>>{};

  String? _draftMessage;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedDraft) return;
    _checkedDraft = true;
    final uid = context.read<AuthProvider?>()?.currentUser?.id;
    if (uid == null) return;
    final draft = _draft = ReportDraftSession(uid, _draftSnapshot);
    for (final controller in _draftControllers) {
      controller.addListener(_scheduleDraft);
    }
    _loadingDraft = true;
    _loadDraft(draft);
  }

  Future<void> _loadDraft(ReportDraftSession session) async {
    final draft = await session.load();
    if (!mounted) return;
    setState(() {
      _savedDrafts.addAll(draft);
      _loadingDraft = false;
    });
  }

  void _selectType(String type) {
    final previousType = _type;
    if (previousType != type &&
        previousType != null &&
        _draft?.hasEdits == true) {
      _savedDrafts[previousType] = _draftSnapshot();
      _draft?.finishEditingType();
    }

    setState(() {
      _choosingType = false;
      if (previousType == type) return;

      // Temporarily clear the type so resetting controllers does not schedule
      // a save for the previous report.
      _type = null;
      for (final controller in _allControllers) {
        controller.clear();
      }
      _category = null;
      _campusLocation = null;
      _custodyLocation = null;
      _selectedImageBytes = null;
      _date = DateTime.now();
      _errorMessage = null;
      _draftMessage = null;
      if (_savedDrafts[type] case final draft?) {
        _restoreDraftFields(draft);
      }
      _type = type;
    });
  }

  void _restoreDraftFields(Map<String, dynamic> draft) {
    if (draft['title'] case final String title) {
      _titleController.text = title;
    }
    if (draft['description'] case final String description) {
      _descriptionController.text = description;
    }
    if (draft['specificLocation'] case final String location) {
      _specificLocationController.text = location;
    }
    _category = itemCategories.contains(draft['category'])
        ? draft['category'] as String
        : null;
    _campusLocation = campusLocations.contains(draft['location'])
        ? draft['location'] as String
        : null;
    _custodyLocation = custodyLocations.contains(draft['custodyLocation'])
        ? draft['custodyLocation'] as String
        : null;
    final date = DateTime.tryParse(draft['date']?.toString() ?? '');
    if (date != null && !date.isAfter(DateTime.now())) _date = date;
    if (draft['photoBytes'] case final Uint8List bytes) {
      _selectedImageBytes = bytes;
    }
    _draftMessage = draft['type'] == 'found'
        ? 'Draft restored. Re-enter any private verification details.'
        : 'Your unfinished report was restored.';
  }

  void _scheduleDraft() {
    if (_type != null) _draft?.scheduleSave();
  }

  Map<String, dynamic> _draftSnapshot() => {
    'type': _type,
    'title': _titleController.text,
    'description': _descriptionController.text,
    'category': _category,
    'location': _campusLocation,
    'specificLocation': _specificLocationController.text,
    'custodyLocation': _custodyLocation,
    'date': _date.toIso8601String(),
    'photoBytes': _selectedImageBytes,
  };

  @override
  void dispose() {
    _draft?.dispose();
    for (final controller in _allControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final earliest = now.subtract(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.isBefore(earliest) ? _date : earliest,
      lastDate: now,
      helpText: _type == 'lost'
          ? 'When did you lose it?'
          : 'When did you find it?',
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
      _scheduleDraft();
    }
  }

  Future<void> _changePhoto(Uint8List? bytes) async {
    setState(() => _selectedImageBytes = bytes);
    final session = _draft;
    final type = _type;
    if (session == null || await session.savePhotoChange()) return;
    if (!mounted || _type != type) return;
    final message = bytes == null
        ? 'Could not remove the saved photo from your draft.'
        : 'Photo attached. Could not save it to your draft on this device.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    final type = _type;
    if (type == null || context.read<ItemProvider>().isLoading) return;
    // Hide keyboard
    FocusScope.of(context).unfocus();

    // Clear previous error
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final itemProvider = context.read<ItemProvider>();

    final user = authProvider.currentUser;
    if (user == null) {
      setState(
        () => _errorMessage = 'User session expired. Please log in again.',
      );
      return;
    }

    if (!authProvider.hasCampusAccess) {
      setState(
        () => _errorMessage = 'Sign in with a verified university account or an approved staff account to post reports.',
      );
      return;
    }

    final error = await itemProvider.reportItem(
      ownerId: user.id,
      type: type,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category!,
      location: _campusLocation!,
      specificLocation: _specificLocationController.text.trim().isNotEmpty
          ? _specificLocationController.text.trim()
          : null,
      custodyLocation: _type == 'found' && _custodyLocation != null
          ? _custodyLocation
          : null,
      verificationQuestion:
          _type == 'found' &&
              _verificationQuestionController.text.trim().isNotEmpty
          ? _verificationQuestionController.text.trim()
          : null,
      date: _date,
      imageFile: switch (_selectedImageBytes) {
        final bytes? => XFile.fromData(bytes),
        null => null,
      },
      secureDetails: _needsSecurity ? _verification.toMap() : null,
    );

    if (error == null) await _draft?.clearAfterSubmission(type);
    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMessage = error);
    } else {
      // Show success and pop back
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _type == 'lost'
                ? 'Lost item report submitted!'
                : 'Found item report submitted!',
          ),
          backgroundColor: Colors.green.shade800,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      Navigator.of(context).pop();
    }
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final reportState = context.watch<ItemProvider>();
    final isLoading = reportState.isLoading;

    if (_choosingType) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F4F0),
        appBar: _buildAppBar(),
        body: _loadingDraft
            ? const Center(child: CircularProgressIndicator())
            : ReportTypePicker(
                hasLostDraft:
                    _savedDrafts.containsKey('lost') ||
                    (_type == 'lost' && _draft?.hasEdits == true),
                hasFoundDraft:
                    _savedDrafts.containsKey('found') ||
                    (_type == 'found' && _draft?.hasEdits == true),
                onSelect: _selectType,
              ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F0),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: AbsorbPointer(
          absorbing: isLoading,
          child: Form(
            key: _formKey,
            onChanged: _scheduleDraft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReportFormHeading(
                  isLost: _type == 'lost',
                  draftMessage: _draftMessage,
                  onChangeType: () => setState(() => _choosingType = true),
                ),
                ReportItemFields(
                  titleController: _titleController,
                  descriptionController: _descriptionController,
                  category: _category,
                  onCategoryChanged: (value) =>
                      setState(() => _category = value),
                ),
                const SizedBox(height: 16),
                ReportLocationFields(
                  location: _campusLocation,
                  custodyLocation: _custodyLocation,
                  isFound: _type == 'found',
                  specificLocationController: _specificLocationController,
                  verificationQuestionController:
                      _verificationQuestionController,
                  onLocationChanged: (value) =>
                      setState(() => _campusLocation = value),
                  onCustodyChanged: (value) =>
                      setState(() => _custodyLocation = value),
                ),
                const SizedBox(height: 16),
                ReportDateField(
                  date: _date,
                  isLost: _type == 'lost',
                  onPick: _pickDate,
                ),
                const SizedBox(height: 16),

                // ── Photo Upload Section ────────────────────────────────
                const ReportSectionHeading('03', 'Help it stand out'),
                ReportPhotoField(
                  previewBytes: _selectedImageBytes,
                  onChanged: _changePhoto,
                ),
                const SizedBox(height: 16),
                if (_needsSecurity)
                  CampusEntrance(
                    child: PrivateVerificationFields(input: _verification),
                  ),

                ReportFormSubmit(
                  isLost: _type == 'lost',
                  isLoading: isLoading,
                  uploadProgress: reportState.uploadProgress,
                  errorMessage: _errorMessage,
                  onSubmit: _submit,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar() => AppBar(
    title: const Text('Report an Item'),
    toolbarHeight: 64,
    backgroundColor: const Color(0xFFF6F4F0),
  );
}
