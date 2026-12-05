import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:yemen_real_estate_portal/core/theme/app_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/l10n/context_l10n.dart';
import '../../../models/location_selection.dart';
import '../../../models/property.dart';
import '../../../models/property_room.dart';
import '../../../models/property_type.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/location_provider.dart';
import '../../../providers/property_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../services/device_location_service.dart';
import '../../../services/storage_service.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/app_page_body.dart';
import '../../../shared/widgets/auth_prompt_dialog.dart';
import '../../../shared/widgets/empty_state_view.dart';

class AddEditPropertyScreen extends ConsumerStatefulWidget {
  final Property? propertyToEdit;

  const AddEditPropertyScreen({super.key, this.propertyToEdit});

  @override
  ConsumerState<AddEditPropertyScreen> createState() =>
      _AddEditPropertyScreenState();
}

class _AddEditPropertyScreenState extends ConsumerState<AddEditPropertyScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _areaController;
  late final TextEditingController _cityController;
  late final TextEditingController _districtController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _bedroomsController;
  late final TextEditingController _bathroomsController;
  late final TextEditingController _numberOfLevelsController;
  late final TextEditingController _totalWidthController;
  late final TextEditingController _totalLengthController;

  /// The picker writes here on every gesture frame, but the form only reads it
  /// when saving (or when building the contract preview). No `setState` per
  /// pan frame — that used to rebuild the whole form while MapLibre rendered.
  late final ValueNotifier<LatLng?> _selectedPin;

  /// Location mode: 'point' for exact pin, 'area' for 100m radius circle.
  String _locationMode = 'point';
  int _radiusMeters = 0;

  /// Canonical governorate key (Arabic data key) currently selected. It is the
  /// single source of truth for the governorate dropdown; `_cityController`
  /// mirrors it because saving and the contract preview read the controller.
  String? _selectedGovernorate;

  LatLng? get _savedPin => _selectedPin.value;

  String _dealType = AppConstants.dealSale;
  String _propertyTypeId = 'apartment';
  String _currency = AppConstants.currencyYer;
  bool _hasOwnershipPledge = false;
  double _commissionRate = 0;
  final List<_RoomFormData> _rooms = [];

  final List<String> _imageUrls = [];
  final List<XFile> _pendingImages = [];

  /// Decoded bytes for locally picked photos, keyed by path. Reading the file
  /// once keeps the previews stable across rebuilds (and works on web, where
  /// `dart:io` is unavailable).
  final Map<String, Future<Uint8List>> _photoBytes = {};

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.propertyToEdit;
    final initialPin = p != null && p.latitude != null && p.longitude != null
        ? LatLng(p.latitude!, p.longitude!)
        : null;
    final authUser = ref.read(authProvider).user;
    // New listings start with the preferred currency from Settings; editing an
    // existing listing always keeps the currency it was saved with. An unknown
    // stored code is normalised so the dropdown never falls back to a raw
    // two-letter value such as "en".
    final preferredCurrency =
        p?.currency ?? ref.read(settingsProvider).currencyCode;
    _currency = AppConstants.supportedCurrencies.contains(preferredCurrency)
        ? preferredCurrency
        : AppConstants.currencyYer;

    _titleController = TextEditingController(text: p?.title ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _priceController = TextEditingController(
      text: p != null ? p.price.toStringAsFixed(0) : '',
    );
    _areaController = TextEditingController(
      text: p?.displayAreaSqm != null
          ? p!.displayAreaSqm!.toStringAsFixed(0)
          : '',
    );
    _cityController = TextEditingController(text: p?.city ?? '');
    _districtController = TextEditingController(text: p?.district ?? '');
    _addressController = TextEditingController(text: p?.addressDetails ?? '');
    _phoneController = TextEditingController(
      text: p?.contactPhone ?? authUser?.phone ?? '',
    );
    _whatsappController = TextEditingController(
      text: p?.contactWhatsapp ?? authUser?.phone ?? '',
    );
    _bedroomsController = TextEditingController(
      text: p != null && p.bedrooms > 0 ? p.bedrooms.toString() : '',
    );
    _bathroomsController = TextEditingController(
      text: p != null && p.bathrooms > 0 ? p.bathrooms.toString() : '',
    );
    _numberOfLevelsController = TextEditingController(
      text: p?.numberOfLevels != null ? p!.numberOfLevels.toString() : '',
    );
    _totalWidthController = TextEditingController(
      text: p?.totalWidth != null ? _fmtNum(p!.totalWidth!) : '',
    );
    _totalLengthController = TextEditingController(
      text: p?.totalLength != null ? _fmtNum(p!.totalLength!) : '',
    );

    if (p != null) {
      _dealType = p.dealType;
      _propertyTypeId = p.propertyTypeId;
      _currency = AppConstants.supportedCurrencies.contains(p.currency)
          ? p.currency
          : AppConstants.currencyYer;
      _hasOwnershipPledge = false; // require explicit confirmation each submit/edit
      _commissionRate = p.commissionRate ?? 0;
      _imageUrls.addAll(p.images.map((img) => img.imageUrl));
      _rooms.addAll(p.rooms.map(_RoomFormData.fromRoom));
      // Keep a stored value that is not in the canonical list (older rows) so
      // editing never loses data; the dropdown adds it as an extra entry.
      _selectedGovernorate = p.city.trim().isEmpty ? null : p.city.trim();
    }
    _selectedPin = ValueNotifier<LatLng?>(initialPin);
    _locationMode = p?.locationType ?? 'point';
    _radiusMeters = p?.radiusMeters?.toInt() ?? 0;

    if (p == null) {
      _resolveInitialLocation();
    }
  }

  Future<void> _resolveInitialLocation() async {
    LatLng? center;
    String gov = 'إب';
    final gps = await DeviceLocationService.currentLocationIfPermitted();
    if (gps.hasPosition && gps.position != null) {
      center = gps.position;
      gov =
          AppConstants.getNearestGovernorate(
            gps.position!.latitude,
            gps.position!.longitude,
          ) ??
          'إب';
    } else {
      final settings = ref.read(settingsProvider);
      final saved = settings.selectedGovernorate.trim();
      if (saved.isNotEmpty) {
        gov = saved;
        final c = AppConstants.getCoordinatesForGovernorate(saved);
        center = LatLng(c.$1, c.$2);
      }
    }
    center ??= DeviceLocationService.ibbCenter;
    gov = gov.trim().isEmpty ? 'إب' : gov;
    if (!mounted) return;
    setState(() {
      _cityController.text = gov;
      _districtController.text = '';
      _selectedGovernorate = gov;
      _selectedPin.value = center;
    });
  }

  @override
  void dispose() {
    _selectedPin.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _bedroomsController.dispose();
    _bathroomsController.dispose();
    _numberOfLevelsController.dispose();
    _totalWidthController.dispose();
    _totalLengthController.dispose();
    for (final room in _rooms) {
      room.dispose();
    }
    super.dispose();
  }

  static String _fmtNum(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  bool get _isApartment => _propertyTypeId == 'apartment';
  bool get _isVilla => _propertyTypeId == 'villa';
  bool get _isShop => _propertyTypeId == 'shop';
  bool get _isOffice => _propertyTypeId == 'office';
  bool get _isOther => _propertyTypeId == 'other';

  bool get _supportsLevels => _isVilla || _isOther;
  bool get _supportsRooms => _isApartment || _isOffice || _isOther;
  bool get _supportsBathrooms =>
      _isApartment || _isShop || _isOffice || _isOther;
  // All types have total W×L in the new spec.
  bool get _supportsTotalDimensions => true;

  Future<void> _pickImages() async {
    final storage = StorageService();
    final picked = await storage.pickMultiImages();
    if (picked.isNotEmpty) {
      setState(() {
        _pendingImages.addAll(picked);
      });
    }
  }

  /// Backend rows sometimes carry an English value in `name_ar` (or vice
  /// versa). Pick the language the user actually selected and never show a raw
  /// code or an empty label.
  String _propertyTypeLabel(PropertyType type) {
    return AppConstants.localizedName(
      arabic: type.nameAr,
      english: type.nameEn,
      fallback: context.l10n.addprop_property_type_label,
    );
  }

  // ---------------------------------------------------------------------------
  // Layout primitives (Material 3)
  //
  // Every control uses the app's filled field theme with a floating label, so
  // labels, hints and validation errors are laid out by `InputDecorator`
  // instead of hand-positioned Text widgets. That removes the old fixed-height
  // label hack (which clipped at large text sizes) and keeps side-by-side
  // fields aligned no matter how long the Arabic caption is.
  // ---------------------------------------------------------------------------

  /// Short, non-blocking guidance above the form. The screen title already
  /// lives in the app bar, so this only carries the "how it works" note.
  Widget _introBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.tips_and_updates_outlined,
            size: 20,
            color: AppColors.primaryInk,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.addprop_intro,
              style: AppFonts.cairo(
                fontSize: 12.5,
                height: 1.45,
                color: AppColors.primaryInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Grouped form section: tonal icon, title, hairline divider, content.
  Widget _sectionCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primaryMuted,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.primaryInk),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: AppColors.divider),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    TextInputAction? textInputAction,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    bool readOnly = false,
    TextDirection? textDirection,
    TextAlign textAlign = TextAlign.start,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      readOnly: readOnly,
      textDirection: textDirection,
      textAlign: textAlign,
      style: AppFonts.cairo(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }

  Widget _dropdownField({
    required String? value,
    required String label,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
    String? hint,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      value: value,
      items: items,
      onChanged: enabled ? onChanged : null,
      validator: validator,
      icon: const Icon(Icons.expand_more_rounded, size: 20),
      style: AppFonts.cairo(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Widget _reviewSheetBody({required bool isDraft}) {
    final isAdmin = ref.read(authProvider).isAdmin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildReviewItem(
          context.l10n.addprop_review_title_label,
          _titleController.text.trim(),
        ),
        _buildReviewItem(
          context.l10n.addprop_review_deal_type_label,
          AppConstants.getDealTypeNameAr(_dealType),
        ),
        _buildReviewItem(
          context.l10n.addprop_review_price_label,
          Formatters.formatCurrency(
            double.tryParse(_priceController.text) ?? 0,
            _currency,
          ),
        ),
        _buildReviewItem(
          context.l10n.addprop_commission_rate,
          '${_fmtNum(_commissionRate.clamp(0, AppConstants.maxCommissionForDeal(_dealType)))}%',
        ),
        _buildReviewItem(
          context.l10n.addprop_review_area_label,
          '${_areaController.text.trim()} ${context.l10n.addprop_sqm_unit}',
        ),
        _buildReviewItem(
          context.l10n.addprop_review_location_label,
          '${AppConstants.getGovernorateNameAr(_cityController.text.trim())}'
          ' - ${AppConstants.getDistrictNameAr(_districtController.text.trim())}',
        ),
        _buildReviewItem(
          context.l10n.addprop_review_phone_label,
          _phoneController.text.trim(),
          valueDirection: TextDirection.ltr,
        ),
        _buildReviewItem(
          context.l10n.addprop_review_status_label,
          isDraft
              ? context.l10n.addprop_status_private_draft
              : (isAdmin
                    ? context.l10n.addprop_status_instant_publish
                    : context.l10n.addprop_status_pending_review),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primaryMuted,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            isAdmin
                ? context.l10n.addprop_admin_publish_note
                : context.l10n.addprop_review_policy_note,
            style: AppFonts.cairo(fontSize: 12, color: AppColors.primaryInk),
          ),
        ),
      ],
    );
  }

  void _showSelfReviewModal({required bool isDraft}) {
    final authUser = ref.read(authProvider).user;
    if (authUser == null || !authUser.isVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.addprop_verified_login_required,
            style: AppFonts.cairo(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      context.push('/login');
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    final totalW = double.tryParse(_totalWidthController.text.trim());
    final totalL = double.tryParse(_totalLengthController.text.trim());
    final hasTotalDims =
        totalW != null && totalW > 0 && totalL != null && totalL > 0;
    final hasAnyRoomDim = _rooms
        .map((r) => r.toRoom())
        .whereType<PropertyRoom>()
        .any((r) => r.hasDimensions);
    final hasAnyRoom = _rooms.isNotEmpty;
    if (!hasTotalDims && !hasAnyRoomDim) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.addprop_dimension_required,
            style: AppFonts.cairo(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (hasAnyRoom && !hasTotalDims) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.addprop_total_dims_required_with_rooms,
            style: AppFonts.cairo(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (!_hasOwnershipPledge) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.addprop_ownership_pledge_required,
            style: AppFonts.cairo(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    showAppSheet(
      context: context,
      builder: (sheetCtx) => AppBottomSheet(
        title: context.l10n.addprop_self_review_title,
        titleIcon: Icons.rate_review_outlined,
        subtitle: context.l10n.addprop_review_intro,
        body: _reviewSheetBody(isDraft: isDraft),
        actions: [
          AppSheetAction(
            label: context.l10n.addprop_edit_data,
            style: AppSheetActionStyle.outlined,
            onPressed: () => Navigator.of(sheetCtx).pop(),
          ),
          AppSheetAction(
            label: isDraft
                ? context.l10n.addprop_save_draft
                : (ref.read(authProvider).isAdmin
                      ? context.l10n.addprop_confirm_publish
                      : context.l10n.addprop_submit_request),
            style: AppSheetActionStyle.filled,
            icon: isDraft ? Icons.drafts_outlined : Icons.send_outlined,
            onPressed: () {
              Navigator.of(sheetCtx).pop();
              final isAdmin = ref.read(authProvider).isAdmin;
              _saveProperty(
                status: isDraft
                    ? AppConstants.statusDraft
                    : (isAdmin
                          ? AppConstants.statusPublished
                          : AppConstants.statusPending),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(String label, String value, {TextDirection? valueDirection}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            flex: 2,
            child: Text(
              '$label:',
              style: AppFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 3,
            child: Text(
              value,
              textDirection: valueDirection,
              textAlign: valueDirection == TextDirection.ltr ? TextAlign.left : null,
              style: AppFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProperty({required String status}) async {
    final authUser = ref.read(authProvider).user;
    if (authUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.addprop_login_required_desc,
            style: AppFonts.cairo(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      context.push('/login');
      return;
    }
    if (!authUser.isVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.addprop_confirm_email_required,
            style: AppFonts.cairo(),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      context.push('/login');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final storage = StorageService();
      final uploadedUrls = List<String>.from(_imageUrls);

      // Upload newly picked images
      for (final image in _pendingImages) {
        final url = await storage.uploadPropertyImage(
          file: image,
          userId: authUser.id,
          propertyId: widget.propertyToEdit?.id ?? 'temp',
        );
        uploadedUrls.add(url);
      }

      // If no images at all, add default high quality property photo
      if (uploadedUrls.isEmpty) {
        uploadedUrls.add(
          'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=1200&q=80',
        );
      }

      final repo = ref.read(propertyRepositoryProvider);

      if (widget.propertyToEdit == null) {
        // Create new
        final defaultCoords = AppConstants.getCoordinatesForGovernorate(
          _cityController.text.trim(),
        );
        final finalLat = _savedPin?.latitude ?? defaultCoords.$1;
        final finalLng = _savedPin?.longitude ?? defaultCoords.$2;

        final details = _collectTypeDetails();
        final newProp = Property(
          id: '',
          ownerId: authUser.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          dealType: _dealType,
          propertyTypeId: _propertyTypeId,
          city: _cityController.text.trim(),
          district: _districtController.text.trim(),
          addressDetails: _addressController.text.trim().isNotEmpty
              ? _addressController.text.trim()
              : null,
          latitude: finalLat,
          longitude: finalLng,
          locationType: _locationMode,
          radiusMeters: _radiusMeters,
          price: double.parse(_priceController.text.trim()),
          currency: _currency,
          areaSqm: details.areaSqm,
          bedrooms: details.bedrooms,
          bathrooms: details.bathrooms,
          numberOfLevels: details.numberOfLevels,
          totalWidth: details.totalWidth,
          totalLength: details.totalLength,
          commissionRate: _commissionRate.clamp(
            0,
            AppConstants.maxCommissionForDeal(_dealType),
          ),
          contactPhone: _phoneController.text.trim(),
          contactWhatsapp: _whatsappController.text.trim().isNotEmpty
              ? _whatsappController.text.trim()
              : null,
          status: status,
          publishingMode: 'self_review',
          hasOwnershipPledge: _hasOwnershipPledge,
          createdAt: DateTime.now(),
          rooms: details.rooms,
        );

        await repo.createProperty(property: newProp, imageUrls: uploadedUrls);
      } else {
        // Update existing
        final defaultCoords = AppConstants.getCoordinatesForGovernorate(
          _cityController.text.trim(),
        );
        final details = _collectTypeDetails();
        final updated = widget.propertyToEdit!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          dealType: _dealType,
          propertyTypeId: _propertyTypeId,
          city: _cityController.text.trim(),
          district: _districtController.text.trim(),
          addressDetails: _addressController.text.trim().isNotEmpty
              ? _addressController.text.trim()
              : null,
          latitude:
              _savedPin?.latitude ??
              widget.propertyToEdit!.latitude ??
              defaultCoords.$1,
          longitude:
              _savedPin?.longitude ??
              widget.propertyToEdit!.longitude ??
              defaultCoords.$2,
          locationType: _locationMode,
          radiusMeters: _radiusMeters,
          price: double.parse(_priceController.text.trim()),
          currency: _currency,
          areaSqm: details.areaSqm,
          bedrooms: details.bedrooms,
          bathrooms: details.bathrooms,
          numberOfLevels: details.numberOfLevels,
          totalWidth: details.totalWidth,
          totalLength: details.totalLength,
          commissionRate: _commissionRate.clamp(
            0,
            AppConstants.maxCommissionForDeal(_dealType),
          ),
          contactPhone: _phoneController.text.trim(),
          contactWhatsapp: _whatsappController.text.trim().isNotEmpty
              ? _whatsappController.text.trim()
              : null,
          status: status,
          rooms: details.rooms,
          clearNumberOfLevels: details.numberOfLevels == null,
          clearTotalWidth: details.totalWidth == null,
          clearTotalLength: details.totalLength == null,
          clearCommissionRate: false,
        );

        await repo.updateProperty(updated);
      }

      ref.invalidate(searchPropertiesProvider);
      ref.invalidate(allMapPropertiesProvider);
      ref.invalidate(featuredPropertiesProvider);
      ref.invalidate(propertiesForSaleProvider);
      ref.invalidate(propertiesForRentProvider);
      ref.invalidate(featuredCountProvider);
      ref.invalidate(propertiesForSaleCountProvider);
      ref.invalidate(propertiesForRentCountProvider);

      setState(() => _isSaving = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == AppConstants.statusPublished
                  ? context.l10n.addprop_published_success
                  : (status == AppConstants.statusPending
                        ? context.l10n.addprop_request_sent_success
                        : context.l10n.addprop_draft_saved_success),
              style: AppFonts.cairo(),
            ),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/my-properties');
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${context.l10n.addprop_save_error}: ${e.toString()}',
              style: AppFonts.cairo(),
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  _TypeDetails _collectTypeDetails() {
    final totalW = double.tryParse(_totalWidthController.text.trim());
    final totalL = double.tryParse(_totalLengthController.text.trim());
    final hasTotalDims =
        totalW != null && totalW > 0 && totalL != null && totalL > 0;

    final validRooms = _rooms
        .map((r) => r.toRoom())
        .whereType<PropertyRoom>()
        .toList(growable: false);

    final rooms = (_supportsRooms || _supportsBathrooms)
        ? validRooms
        : const <PropertyRoom>[];
    final roomEntries = rooms.where((r) => r.isRoom).toList(growable: false);
    final bathEntries = rooms
        .where((r) => r.isBathroom)
        .toList(growable: false);

    final numberOfLevels = _supportsLevels
        ? int.tryParse(_numberOfLevelsController.text.trim())
        : null;

    final areaSqm = hasTotalDims ? totalW * totalL : null;

    return _TypeDetails(
      totalWidth: hasTotalDims ? totalW : null,
      totalLength: hasTotalDims ? totalL : null,
      areaSqm: areaSqm,
      bedrooms: roomEntries.length,
      bathrooms: bathEntries.length,
      numberOfLevels: (numberOfLevels != null && numberOfLevels > 0)
          ? numberOfLevels
          : null,
      rooms: rooms,
    );
  }

  Future<void> _openLocationPicker() async {
    final defaultCoords = AppConstants.getCoordinatesForGovernorate(
      _cityController.text.trim().isEmpty
          ? (_selectedGovernorate ?? 'إب')
          : _cityController.text.trim(),
    );
    final args = LocationPickerArgs(
      initialCenter:
          _selectedPin.value ?? LatLng(defaultCoords.$1, defaultCoords.$2),
      initialMode: _locationMode,
      radiusMeters: _radiusMeters.toDouble(),
      initialGovernorate: _cityController.text.trim().isEmpty
          ? _selectedGovernorate
          : _cityController.text.trim(),
      initialDistrict: _districtController.text.trim(),
    );
    final result = await context.push<LocationSelection>(
      '/location-picker',
      extra: args,
    );
    if (result == null || !mounted) return;
    setState(() {
      _selectedPin.value = result.center;
      _locationMode = result.mode;
      _radiusMeters = result.radiusMeters.toInt();
      if (result.center != null) {
        final gov = AppConstants.getNearestGovernorate(
          result.center!.latitude,
          result.center!.longitude,
        );
        if (gov != null) {
          _cityController.text = gov;
          _selectedGovernorate = gov;
        }
      }
    });
  }

  void _openContractPreview() {
    final tempProp = Property(
      id:
          widget.propertyToEdit?.id ??
          'temp-${DateTime.now().millisecondsSinceEpoch}',
      ownerId: ref.read(authProvider).user?.id ?? 'owner',
      title: _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : context.l10n.misc_listed_property,
      description: _descriptionController.text.trim(),
      dealType: _dealType,
      propertyTypeId: _propertyTypeId,
      city: _cityController.text.trim().isNotEmpty
          ? _cityController.text.trim()
          : 'صنعاء',
      district: _districtController.text.trim(),
      addressDetails: _addressController.text.trim(),
      price: double.tryParse(_priceController.text) ?? 0,
      currency: _currency,
      areaSqm: double.tryParse(_areaController.text) ?? 100,
      contactPhone: _phoneController.text.trim(),
      contactWhatsapp: _whatsappController.text.trim(),
      latitude: _savedPin?.latitude,
      longitude: _savedPin?.longitude,
      createdAt: DateTime.now(),
    );
    context.push('/contract', extra: tempProp);
  }

  // ---------------------------------------------------------------------------
  // Sections
  // ---------------------------------------------------------------------------

  Widget _buildBasicSection() {
    final typesAsync = ref.watch(propertyTypesProvider);
    return _sectionCard(
      title: context.l10n.addprop_section_basic_info,
      icon: Icons.info_outline_rounded,
      children: [
        _textField(
          controller: _titleController,
          label: context.l10n.addprop_title_label,
          hint: context.l10n.addprop_title_hint,
          textInputAction: TextInputAction.next,
          validator: (val) => Validators.requiredField(
            val,
            context.l10n.addprop_title_field_name,
          ),
        ),
        const SizedBox(height: 14),
        // Two mutually exclusive options: a segmented button is the M3 control
        // for this (a dropdown would hide one option behind an extra tap).
        SegmentedButton<String>(
          segments: [
            ButtonSegment<String>(
              value: AppConstants.dealSale,
              icon: const Icon(Icons.sell_outlined, size: 18),
              label: Text(context.l10n.addprop_deal_sale),
            ),
            ButtonSegment<String>(
              value: AppConstants.dealRent,
              icon: const Icon(Icons.key_outlined, size: 18),
              label: Text(context.l10n.addprop_deal_rent),
            ),
          ],
          selected: {_dealType},
          showSelectedIcon: false,
          onSelectionChanged: (selection) => setState(() {
            _dealType = selection.first;
            final max = AppConstants.maxCommissionForDeal(_dealType);
            if (_commissionRate > max) _commissionRate = max;
          }),
          style: SegmentedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            textStyle: AppFonts.cairo(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
            foregroundColor: AppColors.textSecondary,
            selectedForegroundColor: AppColors.textLight,
            selectedBackgroundColor: AppColors.primary,
            side: BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 14),
        typesAsync.when(
          data: (types) {
            final items = types
                .map(
                  (t) => DropdownMenuItem<String>(
                    value: t.id,
                    child: Text(
                      _propertyTypeLabel(t),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList();
            final hasCurrent = items.any((i) => i.value == _propertyTypeId);
            return _dropdownField(
              value: hasCurrent ? _propertyTypeId : null,
              label: context.l10n.addprop_property_type_label,
              items: items,
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _propertyTypeId = val;
                  final supportsRooms = _isApartment || _isOffice || _isOther;
                  final supportsBathrooms =
                      _isApartment || _isShop || _isOffice || _isOther;
                  final supportsLevels = _isVilla || _isOther;
                  _rooms.removeWhere((r) {
                    final isBath = r.type == 'bathroom';
                    final remove = isBath ? !supportsBathrooms : !supportsRooms;
                    if (remove) r.dispose();
                    return remove;
                  });
                  if (!supportsLevels) {
                    _numberOfLevelsController.clear();
                  }
                });
              },
            );
          },
          loading: () => const SizedBox(
            height: 56,
            child: Center(child: LinearProgressIndicator(minHeight: 2)),
          ),
          // Keep the field shell so the form does not jump when the lookup
          // fails; the rest of the form is still fully usable.
          error: (_, __) => _dropdownField(
            value: null,
            label: context.l10n.addprop_property_type_label,
            items: const <DropdownMenuItem<String>>[],
            onChanged: (_) {},
            enabled: false,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceSection() {
    final areaUnit = context.l10n.addprop_sqm_unit;
    final maxCommission = AppConstants.maxCommissionForDeal(_dealType);
    if (_commissionRate > maxCommission) {
      _commissionRate = maxCommission;
    }
    return _sectionCard(
      title: context.l10n.addprop_section_price_area,
      icon: Icons.payments_outlined,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: _textField(
                controller: _priceController,
                label: context.l10n.addprop_price_label,
                hint: context.l10n.addprop_price_hint,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (val) => Validators.positiveNumber(
                  val,
                  context.l10n.addprop_price_field_name,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _dropdownField(
                value: _currency,
                label: context.l10n.addprop_currency_label,
                items: AppConstants.supportedCurrencies
                    .map(
                      (c) => DropdownMenuItem<String>(
                        value: c,
                        child: Text(
                          AppConstants.getCurrencyNameAr(c),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _currency = val);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _buildCommissionControl(maxCommission),
        const SizedBox(height: 14),
        if (_supportsTotalDimensions) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _textField(
                  controller: _totalWidthController,
                  label: context.l10n.addprop_total_width,
                  hint: context.l10n.addprop_dimensions_hint,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _syncAreaFromDimensions(),
                  validator: (val) => Validators.positiveNumber(
                    val,
                    context.l10n.addprop_total_width,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _textField(
                  controller: _totalLengthController,
                  label: context.l10n.addprop_total_length,
                  hint: context.l10n.addprop_dimensions_hint,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _syncAreaFromDimensions(),
                  validator: (val) => Validators.positiveNumber(
                    val,
                    context.l10n.addprop_total_length,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.addprop_details_auto_area,
            style: AppFonts.cairo(fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
        ],
        _textField(
          controller: _areaController,
          label: '${context.l10n.addprop_area_label} ($areaUnit)',
          hint: context.l10n.addprop_area_hint,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          readOnly: true,
        ),
        if (_supportsLevels) ...[
          const SizedBox(height: 14),
          _textField(
            controller: _numberOfLevelsController,
            label: context.l10n.addprop_number_of_levels,
            hint: context.l10n.addprop_na_hint,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
          ),
        ],
      ],
    );
  }

  Widget _buildCommissionControl(double maxCommission) {
    final isSale = _dealType == AppConstants.dealSale;
    final hint = isSale
        ? context.l10n.addprop_commission_sale_hint
        : context.l10n.addprop_commission_rent_hint;
    final value = _commissionRate.clamp(0.0, maxCommission);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.addprop_commission_rate,
                  style: AppFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryMuted,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_fmtNum(value)}%',
                  style: AppFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryInk,
                  ),
                ),
              ),
            ],
          ),
          Semantics(
            label: context.l10n.addprop_commission_rate,
            value: '${_fmtNum(value)}%',
            child: Slider(
              value: value,
              min: 0,
              max: maxCommission,
              divisions: maxCommission.round(),
              label: '${_fmtNum(value)}%',
              onChanged: (v) => setState(() => _commissionRate = v),
            ),
          ),
          Text(
            hint,
            style: AppFonts.cairo(fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.addprop_commission_public_note,
            style: AppFonts.cairo(
              fontSize: 11.5,
              color: AppColors.primaryInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _syncAreaFromDimensions() {
    final w = double.tryParse(_totalWidthController.text.trim());
    final l = double.tryParse(_totalLengthController.text.trim());
    if (w != null && l != null && w > 0 && l > 0) {
      final area = w * l;
      _areaController.text = _fmtNum(area);
      if (mounted) setState(() {});
    }
  }

  Widget _buildRoomsSection() {
    return _sectionCard(
      title: context.l10n.addprop_rooms_bathrooms_title,
      icon: Icons.meeting_room_outlined,
      children: [
        for (var i = 0; i < _rooms.length; i++) ...[
          _buildRoomCard(i),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (_supportsRooms)
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _rooms.add(_RoomFormData(type: 'room'))),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(context.l10n.addprop_add_room),
              ),
            if (_supportsBathrooms)
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _rooms.add(_RoomFormData(type: 'bathroom'))),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(context.l10n.addprop_add_bathroom),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRoomCard(int index) {
    final room = _rooms[index];
    final isBath = room.type == 'bathroom';
    final sameType = _rooms.where((r) => r.type == room.type).toList();
    final typeIndex = sameType.indexOf(room) + 1;
    final defaultName = isBath
        ? context.l10n.addprop_bathroom_default_name(typeIndex)
        : context.l10n.addprop_room_default_name(typeIndex);
    final title = room.name.text.trim().isEmpty
        ? defaultName
        : room.name.text.trim();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isBath ? Icons.bathroom_outlined : Icons.meeting_room_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.l10n.addprop_room_remove,
                onPressed: () => setState(() {
                  final removed = _rooms.removeAt(index);
                  removed.dispose();
                }),
                icon: const Icon(Icons.delete_outline_rounded),
                color: AppColors.error,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _textField(
            controller: room.name,
            label: context.l10n.addprop_room_name,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _textField(
                  controller: room.width,
                  label: context.l10n.addprop_room_width,
                  hint: context.l10n.addprop_dimensions_hint,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _textField(
                  controller: room.length,
                  label: context.l10n.addprop_room_length,
                  hint: context.l10n.addprop_dimensions_hint,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocationSection() {
    // Keep a stored governorate that is not in the canonical list so editing an
    // older row never loses it (same rule as the district field).
    final governorates = <String>[...AppConstants.yemeniGovernorates];
    final selected = _selectedGovernorate;
    if (selected != null &&
        selected.isNotEmpty &&
        !governorates.contains(selected)) {
      governorates.add(selected);
    }

    final currentDistrict = _districtController.text.trim();
    final districts = <String>[
      ...AppConstants.getDistrictsForGovernorate(selected ?? ''),
    ];
    if (currentDistrict.isNotEmpty && !districts.contains(currentDistrict)) {
      districts.add(currentDistrict);
    }

    return _sectionCard(
      title: context.l10n.addprop_section_location,
      icon: Icons.location_on_outlined,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _dropdownField(
                value: selected,
                label: context.l10n.addprop_governorate_label,
                hint: context.l10n.select_city,
                items: governorates
                    .map(
                      (gov) => DropdownMenuItem<String>(
                        value: gov,
                        child: Text(
                          AppConstants.getGovernorateNameAr(gov),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                validator: (val) => Validators.requiredField(
                  val,
                  context.l10n.addprop_governorate_label,
                ),
                onChanged: (val) {
                  if (val == null) return;
                  final coords = AppConstants.getCoordinatesForGovernorate(val);
                  setState(() {
                    _cityController.text = val;
                    _districtController.text = '';
                    _selectedGovernorate = val;
                    _selectedPin.value = LatLng(coords.$1, coords.$2);
                  });
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _dropdownField(
                value:
                    currentDistrict.isNotEmpty &&
                        districts.contains(currentDistrict)
                    ? currentDistrict
                    : null,
                label: context.l10n.addprop_district_label,
                hint: context.l10n.select_district,
                items: districts
                    .map(
                      (d) => DropdownMenuItem<String>(
                        value: d,
                        child: Text(
                          AppConstants.getDistrictNameAr(d),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                validator: (val) => Validators.requiredField(
                  val,
                  context.l10n.addprop_district_field_name,
                ),
                onChanged: (val) =>
                    setState(() => _districtController.text = val ?? ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _textField(
          controller: _addressController,
          label: context.l10n.addprop_address_details_label,
          hint: context.l10n.addprop_address_hint,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 14),
        _buildLocationSummaryCard(context),
      ],
    );
  }

  Widget _buildLocationSummaryCard(BuildContext context) {
    final pin = _selectedPin.value;
    final isArea = _locationMode == 'area';
    final modeLabel = isArea
        ? context.l10n.location_summary_area
        : context.l10n.location_summary_pin;
    final icon = isArea
        ? Icons.radio_button_checked_outlined
        : Icons.location_on_outlined;

    final city = _cityController.text.trim();
    final district = _districtController.text.trim();
    final place = [
      if (city.isNotEmpty) AppConstants.getGovernorateNameAr(city),
      if (district.isNotEmpty) AppConstants.getDistrictNameAr(district),
    ].join(' • ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Icon(icon, color: AppColors.primaryInk, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      place.isEmpty
                          ? context.l10n.location_summary_none
                          : place,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    // Coordinates stay LTR in an RTL layout so the latitude and
                    // longitude never reorder around the comma.
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        pin == null
                            ? context.l10n.addprop_map_center_hint
                            : '${pin.latitude.toStringAsFixed(5)}, '
                                  '${pin.longitude.toStringAsFixed(5)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.cairo(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryMuted,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  modeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _openLocationPicker,
            icon: const Icon(Icons.map_outlined, size: 18),
            label: Text(
              context.l10n.location_change,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection() {
    return _sectionCard(
      title: context.l10n.addprop_section_description_photos,
      icon: Icons.photo_library_outlined,
      children: [
        _textField(
          controller: _descriptionController,
          label: context.l10n.addprop_description_label,
          hint: context.l10n.addprop_description_hint,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          validator: (val) => Validators.requiredField(
            val,
            context.l10n.addprop_description_field_name,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          context.l10n.addprop_photos_label,
          style: AppFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < _imageUrls.length; i++)
              _photoTile(
                image: CachedNetworkImage(
                  imageUrl: _imageUrls[i],
                  fit: BoxFit.cover,
                  memCacheWidth: 220,
                  placeholder: (_, __) =>
                      Container(color: AppColors.surfaceVariant),
                  errorWidget: (_, __, ___) => Container(
                    color: AppColors.surfaceVariant,
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                onRemove: () => setState(() => _imageUrls.removeAt(i)),
              ),
            for (var i = 0; i < _pendingImages.length; i++)
              _photoTile(
                image: FutureBuilder<Uint8List>(
                  future: _photoBytes.putIfAbsent(
                    _pendingImages[i].path,
                    () => _pendingImages[i].readAsBytes(),
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return Image.memory(
                        snapshot.data!,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      );
                    }
                    return Container(
                      color: AppColors.surfaceVariant,
                      child: Icon(
                        Icons.image_outlined,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                    );
                  },
                ),
                onRemove: () => setState(() => _pendingImages.removeAt(i)),
              ),
            _addPhotoTile(),
          ],
        ),
        if (_imageUrls.isEmpty && _pendingImages.isEmpty) ...[
          const SizedBox(height: 10),
          Text(
            context.l10n.addprop_no_images_hint,
            style: AppFonts.cairo(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _addPhotoTile() {
    return SizedBox(
      width: 104,
      height: 104,
      child: Material(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _pickImages,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 24,
                  color: AppColors.primaryInk,
                ),
                const SizedBox(height: 6),
                Text(
                  context.l10n.addprop_add_photos,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _photoTile({required Widget image, required VoidCallback onRemove}) {
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: image,
            ),
          ),
          PositionedDirectional(
            top: 4,
            end: 4,
            child: IconButton(
              tooltip: context.l10n.delete,
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 18),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.55),
                foregroundColor: Colors.white,
                fixedSize: const Size(36, 36),
                minimumSize: const Size(36, 36),
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection() {
    return _sectionCard(
      title: context.l10n.addprop_section_contact_pledge,
      icon: Icons.phone_callback_outlined,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _textField(
                controller: _phoneController,
                label: context.l10n.addprop_phone_label,
                hint: '770000000',
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: Validators.phone,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _textField(
                controller: _whatsappController,
                label: context.l10n.addprop_whatsapp_label,
                hint: context.l10n.addprop_whatsapp_hint,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: AppColors.surfaceVariant,
            child: InkWell(
              child: CheckboxListTile(
                value: _hasOwnershipPledge,
                onChanged: (val) =>
                    setState(() => _hasOwnershipPledge = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsetsDirectional.only(
                  start: 8,
                  end: 12,
                  top: 2,
                  bottom: 2,
                ),
                dense: true,
                activeColor: AppColors.primary,
                checkColor: AppColors.textLight,
                checkboxShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                title: Text(
                  context.l10n.addprop_pledge_text,
                  style: AppFonts.cairo(
                    fontSize: 12,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Contract customization is a sub-task, so it reads as one tappable row
  /// rather than a whole section with a single lone button.
  Widget _contractTile() {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.divider),
      ),
      child: InkWell(
        onTap: _openContractPreview,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryMuted,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.description_outlined,
                  size: 20,
                  color: AppColors.primaryInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.addprop_section_contract,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.cairo(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      context.l10n.addprop_customize_contract,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.cairo(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_left_rounded,
                size: 22,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Docked primary actions: always reachable without scrolling a long form.
  Widget _actionBar(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Material(
      color: AppColors.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + bottomInset),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: _isSaving
                        ? null
                        : () => _showSelfReviewModal(isDraft: true),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(
                      context.l10n.addprop_save_draft,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => _showSelfReviewModal(isDraft: false),
                    icon: _isSaving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textLight,
                            ),
                          )
                        : const Icon(Icons.send_outlined, size: 18),
                    label: Text(
                      context.l10n.addprop_preview_publish,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 14,
                      ),
                      minimumSize: const Size(48, 50),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState.isLoading) {
      return Scaffold(
        appBar: AppHeader(
          title: context.l10n.title_add_property,
          showBack: true,
        ),
        drawer: Responsive.isDesktop(context) ? null : const AppDrawer(),
        body: const AppPageBody(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (!authState.isAuthenticated) {
      return Scaffold(
        appBar: AppHeader(
          title: context.l10n.title_add_property,
          showBack: true,
        ),
        drawer: Responsive.isDesktop(context) ? null : const AppDrawer(),
        body: AppPageBody(
          child: Center(
            child: EmptyStateView(
              icon: Icons.add_business_outlined,
              title: context.l10n.addprop_login_required_title,
              description: context.l10n.addprop_login_required_desc,
              actionText: context.l10n.addprop_login_required_action,
              onAction: () => AuthPromptDialog.show(
                context,
                message: context.l10n.addprop_login_required_desc,
                redirectTo: '/add-property',
              ),
            ),
          ),
        ),
      );
    }

    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      appBar: AppHeader(title: context.l10n.title_add_property, showBack: true),
      drawer: Responsive.isDesktop(context) ? null : const AppDrawer(),
      body: AppPageBody(
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                // Clearance for the docked action bar + keyboard so focused
                // fields can scroll above both.
                padding: EdgeInsets.only(bottom: 120 + bottomInset + (keyboardInset > 0 ? 16 : 0)),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _introBanner(),
                            const SizedBox(height: 14),
                            _buildBasicSection(),
                            const SizedBox(height: 14),
                            _buildPriceSection(),
                            if (_supportsRooms || _supportsBathrooms) ...[
                              const SizedBox(height: 14),
                              _buildRoomsSection(),
                            ],
                            const SizedBox(height: 14),
                            _buildLocationSection(),
                            const SizedBox(height: 14),
                            _buildDescriptionSection(),
                            const SizedBox(height: 14),
                            _buildContactSection(),
                            const SizedBox(height: 14),
                            _contractTile(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (keyboardInset == 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _actionBar(context),
              ),
          ],
        ),
      ),
    );
  }
}

class _TypeDetails {
  final double? totalWidth;
  final double? totalLength;
  final double? areaSqm;
  final int bedrooms;
  final int bathrooms;
  final int? numberOfLevels;
  final List<PropertyRoom> rooms;

  const _TypeDetails({
    required this.totalWidth,
    required this.totalLength,
    required this.areaSqm,
    required this.bedrooms,
    required this.bathrooms,
    required this.numberOfLevels,
    required this.rooms,
  });
}

class _RoomFormData {
  final TextEditingController name;
  final TextEditingController width;
  final TextEditingController length;
  String type; // 'room' or 'bathroom'

  _RoomFormData({
    String? name,
    String? width,
    String? length,
    this.type = 'room',
  }) : name = TextEditingController(text: name ?? ''),
       width = TextEditingController(text: width ?? ''),
       length = TextEditingController(text: length ?? '');

  factory _RoomFormData.fromRoom(PropertyRoom room) {
    return _RoomFormData(
      name: room.name,
      width: (room.widthM ?? 0) > 0
          ? _AddEditPropertyScreenState._fmtNum(room.widthM!)
          : '',
      length: (room.lengthM ?? 0) > 0
          ? _AddEditPropertyScreenState._fmtNum(room.lengthM!)
          : '',
      type: room.type,
    );
  }

  PropertyRoom? toRoom() {
    final w = double.tryParse(width.text.trim());
    final l = double.tryParse(length.text.trim());
    final hasDims = w != null && l != null && w > 0 && l > 0;
    final nameText = name.text.trim();
    // Allow room entry without dims (dims optional), but keep type/name.
    return PropertyRoom(
      name: nameText.isEmpty ? null : nameText,
      type: type,
      widthM: hasDims ? w : null,
      lengthM: hasDims ? l : null,
    );
  }

  void dispose() {
    name.dispose();
    width.dispose();
    length.dispose();
  }
}
