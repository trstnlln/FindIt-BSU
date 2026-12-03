import 'package:flutter/material.dart';

import '../../utils/helpers.dart';
import 'report_verification_fields.dart';

class ReportSectionHeading extends StatelessWidget {
  const ReportSectionHeading(this.number, this.title, {super.key});

  final String number;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16, top: 8),
    child: Row(
      children: [
        Text(
          number,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class ReportItemFields extends StatelessWidget {
  const ReportItemFields({
    super.key,
    required this.titleController,
    required this.descriptionController,
    required this.category,
    required this.onCategoryChanged,
  });

  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final String? category;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ReportSectionHeading('01', 'About the item'),
      _buildTitleField(),
      const SizedBox(height: 16),
      _buildDescriptionField(),
      const SizedBox(height: 16),
      _buildCategoryDropdown(),
    ],
  );

  Widget _buildTitleField() {
    return TextFormField(
      maxLength: 120,
      controller: titleController,
      textInputAction: TextInputAction.next,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'Item title',
        hintText: 'e.g. Blue Umbrella, Black Wallet, TI-84 Calculator',
        prefixIcon: const Icon(Icons.title_rounded),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter a title for the item.';
        }
        if (value.trim().length < 3) {
          return 'Title must be at least 3 characters.';
        }
        return null;
      },
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      maxLength: 2000,
      controller: descriptionController,
      textInputAction: TextInputAction.newline,
      textCapitalization: TextCapitalization.sentences,
      maxLines: 4,
      decoration: InputDecoration(
        labelText: 'Description',
        hintText:
            'Color, brand, distinguishing marks, sticker, case details...',
        alignLabelWithHint: true,
        prefixIcon: const Padding(
          padding: EdgeInsets.only(bottom: 60),
          child: Icon(Icons.description_outlined),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please describe the item.';
        }
        if (value.trim().length < 10) {
          return 'Description must be at least 10 characters.';
        }
        return null;
      },
    );
  }

  Widget _buildCategoryDropdown() => _reportDropdown(
    value: category,
    label: 'Category',
    icon: Icons.category_outlined,
    options: itemCategories,
    onChanged: onCategoryChanged,
    requiredMessage: 'Please select a category.',
  );
}

class ReportLocationFields extends StatelessWidget {
  const ReportLocationFields({
    super.key,
    required this.location,
    required this.custodyLocation,
    required this.isFound,
    required this.specificLocationController,
    required this.verificationQuestionController,
    required this.onLocationChanged,
    required this.onCustodyChanged,
  });

  final String? location;
  final String? custodyLocation;
  final bool isFound;
  final TextEditingController specificLocationController;
  final TextEditingController verificationQuestionController;
  final ValueChanged<String?> onLocationChanged;
  final ValueChanged<String?> onCustodyChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ReportSectionHeading('02', 'Where and when'),
      _buildLocationDropdown(),
      const SizedBox(height: 16),
      _buildSpecificLocationField(),
      if (isFound) ...[
        const SizedBox(height: 16),
        _buildCustodyDropdown(),
        const SizedBox(height: 16),
        VerificationQuestionField(controller: verificationQuestionController),
      ],
    ],
  );

  Widget _buildLocationDropdown() => _reportDropdown(
    value: location,
    label: 'Campus location',
    icon: Icons.location_on_outlined,
    options: campusLocations,
    onChanged: onLocationChanged,
    requiredMessage: 'Please select a campus location.',
  );

  Widget _buildSpecificLocationField() {
    return TextFormField(
      controller: specificLocationController,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'Floor / Room / Area (Optional)',
        hintText: 'e.g. 3rd Floor Rm 304, Drafting Table 4, Canteen Table #5',
        prefixIcon: const Icon(Icons.meeting_room_outlined),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildCustodyDropdown() => _reportDropdown(
    value: custodyLocation,
    label: 'Custody / Where did you turn it over? (Optional)',
    icon: Icons.shield_outlined,
    options: custodyLocations,
    labelForOption: custodyLocationLabel,
    onChanged: onCustodyChanged,
  );
}

Widget _reportDropdown({
  required String? value,
  required String label,
  required IconData icon,
  required List<String> options,
  required ValueChanged<String?> onChanged,
  String? requiredMessage,
  String Function(String)? labelForOption,
}) {
  return DropdownButtonFormField<String>(
    initialValue: value,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    isExpanded: true,
    items: [
      for (final option in options)
        DropdownMenuItem(
          value: option,
          child: Text(labelForOption?.call(option) ?? option),
        ),
    ],
    onChanged: onChanged,
    validator: requiredMessage == null
        ? null
        : (value) => (value?.isEmpty ?? true) ? requiredMessage : null,
  );
}

class ReportDateField extends StatelessWidget {
  const ReportDateField({
    super.key,
    required this.date,
    required this.isLost,
    required this.onPick,
  });

  final DateTime date;
  final bool isLost;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateText = '${date.month}/${date.day}/${date.year}';

    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: isLost ? 'Date lost' : 'Date found',
          prefixIcon: const Icon(Icons.calendar_today_rounded),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(dateText, style: TextStyle(color: colorScheme.onSurface)),
      ),
    );
  }
}
