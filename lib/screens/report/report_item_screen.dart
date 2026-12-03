import 'dart:typed_data';
import 'dart:async';

import '../../services/report_draft_store.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/item_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/form_error_banner.dart';
import '../../widgets/campus_motion.dart';
import 'report_item_fields.dart';
import 'report_photo_field.dart';
import 'report_photo_source.dart';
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
  final ImagePicker _picker = ImagePicker();
  final _amountController = TextEditingController();
  final _conditionController = TextEditingController();
  final _q1Controller = TextEditingController();
  final _a1Controller = TextEditingController();
  final _q2Controller = TextEditingController();
  final _a2Controller = TextEditingController();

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
  XFile? _selectedImage; // picked image file
  Uint8List? _selectedImageBytes; // bytes for preview across all platforms
  String? _errorMessage;

  Timer? _draftTimer;
  AppLifecycleListener? _draftLifecycle;
  final _drafts = ReportDraftStore();
  String? _draftOwner;
  bool _checkedDraft = false;
  bool _loadingDraft = false;
  bool _draftChanged = false;
  Map<String, dynamic>? _savedDraft;

  String? get _savedDraftType => _savedDraft == null
      ? null
      : (_savedDraft!['type'] == 'found' ? 'found' : 'lost');

  bool _submitted = false;
  String? _draftMessage;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedDraft) return;
    _checkedDraft = true;
    final uid = context.read<AuthProvider?>()?.currentUser?.id;
    if (uid == null) return;
    _draftOwner = uid;
    _draftLifecycle = AppLifecycleListener(onHide: _saveDraft);
    for (final controller in [
      _titleController,
      _descriptionController,
      _specificLocationController,
    ]) {
      controller.addListener(_scheduleDraft);
    }
    _loadingDraft = true;
    _loadDraft(uid);
  }

  Future<void> _loadDraft(String uid) async {
    Map<String, dynamic>? draft;
    try {
      draft = await _drafts.load(uid);
    } catch (_) {
      // Draft storage is optional.
    }
    if (!mounted) return;
    setState(() {
      _savedDraft = draft;
      _loadingDraft = false;
    });
  }

  void _selectType(String type) {
    final previousType = _type;
    setState(() {
      if (previousType == null && _savedDraftType == type) {
        _restoreDraftFields(_savedDraft!);
      }
      _type = type;
      _choosingType = false;
      if (previousType != type) _errorMessage = null;
      if (type == 'lost') {
        _custodyLocation = null;
        _verificationQuestionController.clear();
      }
    });
    if (previousType != null &&
        previousType != type &&
        (_draftChanged || _draftMessage != null)) {
      _scheduleDraft();
    }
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
    _draftMessage = 'Your unfinished report was restored. Reattach photos and private verification details.';
  }

  void _scheduleDraft() {
    if (_type == null || _draftOwner == null) return;
    _draftChanged = true;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 500), _saveDraft);
  }

  Future<void> _saveDraft() async {
    if (!_draftChanged || _draftOwner == null || _submitted) return;
    try {
      await _drafts.save(_draftOwner!, {
        'type': _type,
        'title': _titleController.text,
        'description': _descriptionController.text,
        'category': _category,
        'location': _campusLocation,
        'specificLocation': _specificLocationController.text,
        'custodyLocation': _custodyLocation,
        'date': _date.toIso8601String(),
      });
    } catch (_) {
      /* Keep the in-memory form on storage failure. */
    }
  }

  @override
  void dispose() {
    _draftLifecycle?.dispose();
    _draftTimer?.cancel();
    _saveDraft();
    _titleController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _conditionController.dispose();
    _q1Controller.dispose();
    _a1Controller.dispose();
    _q2Controller.dispose();
    _a2Controller.dispose();
    _specificLocationController.dispose();
    _verificationQuestionController.dispose();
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

  /// Picks an image from the specified [source] and compresses it
  /// using built-in quality and dimension constraints.
  Future<void> _pickImage(ImageSource source) async {
    try {
      final photo = await pickReportPhoto(_picker, source);
      if (photo == null || !mounted) return;
      setState(() {
        _selectedImage = photo.file;
        _selectedImageBytes = photo.bytes;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FormatException ? e.message : 'Could not open a photo. Check camera or photo permissions and try again.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _showImageSourcePicker() async {
    final source = await chooseReportPhotoSource(context);
    if (source != null && mounted) await _pickImage(source);
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _selectedImageBytes = null;
    });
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

    if (!context.read<AuthProvider>().hasCampusAccess) {
      setState(
        () => _errorMessage = 'Sign in with a verified university account or an approved staff account to post reports.',
      );
      return;
    }

    final error = await itemProvider.reportItem(
      ownerId: authProvider.currentUser!.id,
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
      imageFile: _selectedImage,
      secureDetails: _needsSecurity
          ? {
              'exactAmount': _amountController.text.trim(),
              'foundCondition': _conditionController.text.trim(),
              'questions': [
                _q1Controller.text.trim(),
                _q2Controller.text.trim(),
              ],
              'answers': [_a1Controller.text.trim(), _a2Controller.text.trim()],
            }
          : null,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMessage = error);
    } else {
      _submitted = true;
      _draftTimer?.cancel();
      if (_draftOwner != null) {
        try {
          await _drafts.clear(_draftOwner!);
        } catch (_) {}
      }
      if (!mounted) return;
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
    final colorScheme = Theme.of(context).colorScheme;
    final reportState = context.watch<ItemProvider>();
    final isLoading = reportState.isLoading;

    if (_choosingType) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F4F0),
        appBar: _buildAppBar(),
        body: _loadingDraft
            ? const Center(child: CircularProgressIndicator())
            : ReportTypePicker(
                draftType: _type == null ? _savedDraftType : null,
                draftTitle: _savedDraft?['title'] is String
                    ? _savedDraft!['title'] as String
                    : null,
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
                Text(
                  'Let’s bring it back.',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'A few details can make someone’s day.',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                if (_draftMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(_draftMessage!),
                  ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(
                      _type == 'lost'
                          ? 'Lost item report'
                          : 'Found item report',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    TextButton(
                      onPressed: () => setState(() => _choosingType = true),
                      child: const Text('Change report type'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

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
                  onChoose: _showImageSourcePicker,
                  onRemove: _removeImage,
                ),
                const SizedBox(height: 16),
                if (_needsSecurity)
                  CampusEntrance(
                    child: PrivateVerificationFields(
                      amountController: _amountController,
                      conditionController: _conditionController,
                      q1Controller: _q1Controller,
                      a1Controller: _a1Controller,
                      q2Controller: _q2Controller,
                      a2Controller: _a2Controller,
                    ),
                  ),

                // ── Error Banner ────────────────────────────────────────
                if (_errorMessage != null) ...[
                  FormErrorBanner(message: _errorMessage!),
                  const SizedBox(height: 12),
                ],

                // ── Submit Button ───────────────────────────────────────
                const SizedBox(height: 8),
                if (isLoading) ...[
                  LinearProgressIndicator(value: reportState.uploadProgress),
                  const SizedBox(height: 8),
                  Text(
                    reportState.uploadProgress == null
                        ? 'Saving your report…'
                        : 'Uploading photo: ${(reportState.uploadProgress! * 100).round()}%',
                  ),
                  const SizedBox(height: 12),
                ],
                _buildSubmitButton(isLoading),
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

  Widget _buildSubmitButton(bool isLoading) {
    return FilledButton(
      onPressed: isLoading ? null : _submit,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        elevation: 3,
        shadowColor: Theme.of(context).colorScheme.primary
            .withValues(alpha: .28),
      ),
      child: isLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Text(
              _type == 'lost' ? 'Submit Lost Report' : 'Submit Found Report',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }
}
