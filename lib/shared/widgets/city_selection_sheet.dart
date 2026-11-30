import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/context_l10n.dart';
import 'app_bottom_sheet.dart';

/// The city scope saved in Settings and used by Home/Map defaults.
class CitySelection {
  const CitySelection({required this.governorate, this.district = ''});

  final String governorate;
  final String district;

  @override
  String toString() => 'CitySelection($governorate, $district)';
}

/// Opens the shared, searchable governorate/district picker.
///
/// The sheet is deliberately not dismissible by tapping the scrim: first-run
/// onboarding always needs a confirmed city. The current selection is prefilled
/// and the confirm button is always enabled, so there is no dead end.
Future<CitySelection?> showCitySelectionSheet({
  required BuildContext context,
  required CitySelection initial,
  String? title,
  String? message,
}) {
  return showAppSheet<CitySelection>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    builder: (_) =>
        CitySelectionSheet(initial: initial, title: title, message: message),
  );
}

/// Material 3 city picker used by first-run onboarding and Settings.
class CitySelectionSheet extends StatefulWidget {
  const CitySelectionSheet({
    super.key,
    required this.initial,
    this.title,
    this.message,
  });

  final CitySelection initial;
  final String? title;
  final String? message;

  @override
  State<CitySelectionSheet> createState() => _CitySelectionSheetState();
}

class _CitySelectionSheetState extends State<CitySelectionSheet> {
  late String _governorate = widget.initial.governorate.trim().isEmpty
      ? 'إب'
      : widget.initial.governorate.trim();
  late String _district = widget.initial.district.trim();

  List<String> get _governorateOptions {
    final options = List<String>.from(AppConstants.yemeniGovernorates);
    if (!options.contains(_governorate)) options.insert(0, _governorate);
    return options;
  }

  List<String> get _districtOptions {
    final options = AppConstants.getDistrictsForGovernorate(_governorate);
    if (_district.isNotEmpty && !options.contains(_district)) {
      return <String>[_district, ...options];
    }
    return options;
  }

  String _governorateLabel(String value) =>
      AppConstants.getGovernorateNameAr(value);

  String _districtLabel(String value) {
    if (value.isEmpty) {
      return '${context.l10n.map_all_districts_in} ${_governorateLabel(_governorate)}';
    }
    return AppConstants.getDistrictNameAr(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppBottomSheet(
      title: widget.title ?? l10n.onb_city_title,
      subtitle: widget.message ?? l10n.onb_city_message,
      titleIcon: Icons.location_city_outlined,
      centerHeader: true,
      showHandle: false,
      showCloseButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownMenu<String>(
            expandedInsets: EdgeInsets.zero,
            initialSelection: _governorate,
            requestFocusOnTap: true,
            enableFilter: true,
            label: Text(l10n.map_governorate),
            menuHeight: 260,
            dropdownMenuEntries: [
              for (final gov in _governorateOptions)
                DropdownMenuEntry<String>(
                  value: gov,
                  label: _governorateLabel(gov),
                  leadingIcon: const Icon(Icons.location_city_outlined),
                ),
            ],
            onSelected: (value) {
              if (value == null) return;
              setState(() {
                _governorate = value;
                _district = '';
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownMenu<String>(
            // Recreate the district field when the governorate changes so its
            // label/options follow the new scope.
            key: ValueKey('district-$_governorate'),
            expandedInsets: EdgeInsets.zero,
            // An empty district must render the hint (not a selected empty
            // entry), otherwise changing the governorate can leave the old
            // hint text visible.
            initialSelection: _district.isEmpty ? null : _district,
            requestFocusOnTap: true,
            enableFilter: true,
            label: Text(l10n.map_district_in),
            hintText: _districtLabel(''),
            menuHeight: 260,
            dropdownMenuEntries: [
              DropdownMenuEntry<String>(
                value: '',
                label: _districtLabel(''),
                leadingIcon: const Icon(Icons.format_list_bulleted_rounded),
              ),
              for (final district in _districtOptions)
                DropdownMenuEntry<String>(
                  value: district,
                  label: _districtLabel(district),
                ),
            ],
            onSelected: (value) {
              setState(() => _district = value ?? '');
            },
          ),
        ],
      ),
      actions: [
        AppSheetAction(
          label: l10n.onb_city_confirm,
          icon: Icons.check_rounded,
          style: AppSheetActionStyle.filled,
          onPressed: () => Navigator.of(
            context,
          ).pop(CitySelection(governorate: _governorate, district: _district)),
        ),
      ],
    );
  }
}
