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
import '../../../models/property_type.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/location_provider.dart';
import '../../../providers/property_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../services/device_location_service.dart';
import '../../../services/storage_service.dart';
import '../../../shared/widgets/app_footer.dart';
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

  /// The picker writes here on every gesture frame, but the form only reads it
  /// when saving (or when building the contract preview). No `setState` per
  /// pan frame — that used to rebuild the whole form while MapLibre rendered.
  late final ValueNotifier<LatLng?> _selectedPin;

  /// Location mode: 'point' for exact pin, 'area' for 100m radius circle.
  String _locationMode = 'point';
  int _radiusMeters = 0;
  String? _selectedGovernorate;

  LatLng? get _savedPin => _selectedPin.value;

  String _dealType = AppConstants.dealSale;
  String _propertyTypeId = 'apartment';
  String _currency = AppConstants.currencyYer;
  bool _hasOwnershipPledge = true;

  final List<String> _imageUrls = [];
  final List<XFile> _pendingImages = [];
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
      text: p != null ? p.areaSqm.toStringAsFixed(0) : '',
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

    if (p != null) {
      _dealType = p.dealType;
      _propertyTypeId = p.propertyTypeId;
      _currency = AppConstants.supportedCurrencies.contains(p.currency)
          ? p.currency
          : AppConstants.currencyYer;
      _hasOwnershipPledge = p.hasOwnershipPledge;
      _imageUrls.addAll(p.images.map((img) => img.imageUrl));
      _selectedGovernorate = p.city;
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
    super.dispose();
  }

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

  /// Fixed-height labels keep side-by-side fields aligned when an Arabic
  /// caption wraps onto a second line.
  Widget _formLabel(String text) {
    return SizedBox(
      height: 36,
      child: Text(
        text,
        style: AppFonts.cairo(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppColors.textSecondary,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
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
        body: Column(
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
              context.l10n.addprop_review_area_label,
              '${_areaController.text.trim()} ${context.l10n.addprop_sqm_unit}',
            ),
            _buildReviewItem(
              context.l10n.addprop_review_location_label,
              '${_cityController.text.trim()} - ${_districtController.text.trim()}',
            ),
            _buildReviewItem(
              context.l10n.addprop_review_phone_label,
              _phoneController.text.trim(),
            ),
            _buildReviewItem(
              context.l10n.addprop_review_status_label,
              isDraft
                  ? context.l10n.addprop_status_private_draft
                  : (ref.read(authProvider).isAdmin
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
                ref.read(authProvider).isAdmin
                    ? context.l10n.addprop_admin_publish_note
                    : context.l10n.addprop_review_policy_note,
                style: AppFonts.cairo(
                  fontSize: 12,
                  color: AppColors.primaryInk,
                ),
              ),
            ),
          ],
        ),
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

  Widget _buildReviewItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
    if (authUser == null || !authUser.isVerified) {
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
          areaSqm: double.parse(_areaController.text.trim()),
          bedrooms: int.tryParse(_bedroomsController.text.trim()) ?? 0,
          bathrooms: int.tryParse(_bathroomsController.text.trim()) ?? 0,
          contactPhone: _phoneController.text.trim(),
          contactWhatsapp: _whatsappController.text.trim().isNotEmpty
              ? _whatsappController.text.trim()
              : null,
          status: status,
          publishingMode: 'self_review',
          hasOwnershipPledge: _hasOwnershipPledge,
          createdAt: DateTime.now(),
        );

        await repo.createProperty(property: newProp, imageUrls: uploadedUrls);
      } else {
        // Update existing
        final defaultCoords = AppConstants.getCoordinatesForGovernorate(
          _cityController.text.trim(),
        );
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
          areaSqm: double.parse(_areaController.text.trim()),
          bedrooms: int.tryParse(_bedroomsController.text.trim()) ?? 0,
          bathrooms: int.tryParse(_bathroomsController.text.trim()) ?? 0,
          contactPhone: _phoneController.text.trim(),
          contactWhatsapp: _whatsappController.text.trim().isNotEmpty
              ? _whatsappController.text.trim()
              : null,
          status: status,
        );

        await repo.updateProperty(updated);
      }

      ref.refresh(searchPropertiesProvider);
      ref.refresh(allMapPropertiesProvider);
      ref.refresh(featuredPropertiesProvider);
      ref.refresh(propertiesForSaleProvider);
      ref.refresh(propertiesForRentProvider);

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

  Widget _buildLocationSummaryCard(BuildContext context) {
    final pin = _selectedPin.value;
    final isArea = _locationMode == 'area';
    final modeLabel = isArea
        ? context.l10n.location_summary_area
        : context.l10n.location_summary_pin;
    final icon = isArea
        ? Icons.radio_button_checked_outlined
        : Icons.location_on_outlined;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: -2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primaryInk, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modeLabel,
                      style: AppFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      pin == null
                          ? context.l10n.location_summary_none
                          : '${pin.latitude.toStringAsFixed(5)}, '
                                '${pin.longitude.toStringAsFixed(5)}',
                      style: AppFonts.cairo(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _openLocationPicker,
            icon: const Icon(Icons.map_rounded, size: 18),
            label: Text(context.l10n.location_change),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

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

    final typesAsync = ref.watch(propertyTypesProvider);

    return Scaffold(
      appBar: AppHeader(title: context.l10n.title_add_property, showBack: true),
      drawer: Responsive.isDesktop(context) ? null : const AppDrawer(),
      body: AppPageBody(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 30,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Page Title
                          Text(
                            widget.propertyToEdit == null
                                ? context.l10n.addprop_new_title
                                : context.l10n.addprop_edit_title,
                            style: AppFonts.cairo(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.l10n.addprop_intro,
                            style: AppFonts.cairo(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Section 1: Basic Ad Info
                          _buildSectionCard(
                            title: context.l10n.addprop_section_basic_info,
                            icon: Icons.info_outline,
                            children: [
                              Text(
                                context.l10n.addprop_title_label,
                                style: AppFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _titleController,
                                validator: (val) => Validators.requiredField(
                                  val,
                                  context.l10n.addprop_title_field_name,
                                ),
                                decoration: InputDecoration(
                                  hintText: context.l10n.addprop_title_hint,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Deal Type & Property Type Row
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_deal_type_label,
                                        ),
                                        const SizedBox(height: 6),
                                        DropdownButtonFormField<String>(
                                          isExpanded: true,
                                          value: _dealType,
                                          items: [
                                            DropdownMenuItem(
                                              value: AppConstants.dealSale,
                                              child: Text(
                                                context.l10n.addprop_deal_sale,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppFonts.cairo(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            DropdownMenuItem(
                                              value: AppConstants.dealRent,
                                              child: Text(
                                                context.l10n.addprop_deal_rent,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppFonts.cairo(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ],
                                          onChanged: (val) {
                                            if (val != null) {
                                              setState(() => _dealType = val);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context
                                              .l10n
                                              .addprop_property_type_label,
                                        ),
                                        const SizedBox(height: 6),
                                        typesAsync.when(
                                          data: (types) =>
                                              DropdownButtonFormField<String>(
                                                isExpanded: true,
                                                value: _propertyTypeId,
                                                items: types
                                                    .map(
                                                      (t) => DropdownMenuItem(
                                                        value: t.id,
                                                        child: Text(
                                                          _propertyTypeLabel(t),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: AppFonts.cairo(
                                                            fontSize: 13,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                                onChanged: (val) {
                                                  if (val != null) {
                                                    setState(
                                                      () =>
                                                          _propertyTypeId = val,
                                                    );
                                                  }
                                                },
                                              ),
                                          loading: () =>
                                              const LinearProgressIndicator(),
                                          error: (_, __) =>
                                              const SizedBox.shrink(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Section 2: Pricing & Area
                          _buildSectionCard(
                            title: context.l10n.addprop_section_price_area,
                            icon: Icons.payments_outlined,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_price_label,
                                        ),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _priceController,
                                          keyboardType: TextInputType.number,
                                          validator: (val) =>
                                              Validators.positiveNumber(
                                                val,
                                                context
                                                    .l10n
                                                    .addprop_price_field_name,
                                              ),
                                          decoration: InputDecoration(
                                            hintText:
                                                context.l10n.addprop_price_hint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_currency_label,
                                        ),
                                        const SizedBox(height: 6),
                                        DropdownButtonFormField<String>(
                                          isExpanded: true,
                                          value: _currency,
                                          items: AppConstants
                                              .supportedCurrencies
                                              .map(
                                                (c) => DropdownMenuItem(
                                                  value: c,
                                                  child: Text(
                                                    AppConstants.getCurrencyNameAr(
                                                      c,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppFonts.cairo(
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (val) {
                                            if (val != null) {
                                              setState(() => _currency = val);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_area_label,
                                        ),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _areaController,
                                          keyboardType: TextInputType.number,
                                          validator: (val) =>
                                              Validators.positiveNumber(
                                                val,
                                                context
                                                    .l10n
                                                    .addprop_area_field_name,
                                              ),
                                          decoration: InputDecoration(
                                            hintText:
                                                context.l10n.addprop_area_hint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_bedrooms_label,
                                        ),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _bedroomsController,
                                          keyboardType: TextInputType.number,
                                          decoration: InputDecoration(
                                            hintText:
                                                context.l10n.addprop_na_hint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_bathrooms_label,
                                        ),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _bathroomsController,
                                          keyboardType: TextInputType.number,
                                          decoration: InputDecoration(
                                            hintText:
                                                context.l10n.addprop_na_hint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Section 3: Location
                          _buildSectionCard(
                            title: context.l10n.addprop_section_location,
                            icon: Icons.location_on_outlined,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context
                                              .l10n
                                              .addprop_governorate_label,
                                        ),
                                        const SizedBox(height: 6),
                                        DropdownButtonFormField<String>(
                                          isExpanded: true,
                                          value:
                                              AppConstants.yemeniGovernorates
                                                  .contains(
                                                    _cityController.text.trim(),
                                                  )
                                              ? _cityController.text.trim()
                                              : 'صنعاء',
                                          items: AppConstants.yemeniGovernorates
                                              .map(
                                                (gov) => DropdownMenuItem(
                                                  value: gov,
                                                  child: Text(
                                                    AppConstants.getGovernorateNameAr(
                                                      gov,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppFonts.cairo(
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (val) {
                                            if (val != null) {
                                              final coords =
                                                  AppConstants.getCoordinatesForGovernorate(
                                                    val,
                                                  );
                                              setState(() {
                                                _cityController.text = val;
                                                _districtController.text = '';
                                                _selectedGovernorate = val;
                                                _selectedPin.value = LatLng(
                                                  coords.$1,
                                                  coords.$2,
                                                );
                                              });
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_district_label,
                                        ),
                                        const SizedBox(height: 6),
                                        // Unified district dropdown — same style
                                        // as the governorate dropdown above,
                                        // with canonical localized names. A
                                        // stored custom district is preserved
                                        // as an extra entry so no data is lost.
                                        Builder(
                                          builder: (context) {
                                            final currentGov =
                                                _cityController.text
                                                    .trim()
                                                    .isNotEmpty
                                                ? _cityController.text.trim()
                                                : 'صنعاء';
                                            final knownDistricts =
                                                AppConstants.getDistrictsForGovernorate(
                                                  currentGov,
                                                );
                                            final currentDistrict =
                                                _districtController.text.trim();
                                            final districtItems = <String>[
                                              ...knownDistricts,
                                            ];
                                            if (currentDistrict.isNotEmpty &&
                                                !districtItems.contains(
                                                  currentDistrict,
                                                )) {
                                              districtItems.add(
                                                currentDistrict,
                                              );
                                            }
                                            return DropdownButtonFormField<
                                              String
                                            >(
                                              isExpanded: true,
                                              value:
                                                  currentDistrict.isNotEmpty &&
                                                      districtItems.contains(
                                                        currentDistrict,
                                                      )
                                                  ? currentDistrict
                                                  : null,
                                              hint: Text(
                                                context
                                                    .l10n
                                                    .addprop_district_hint,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppFonts.cairo(
                                                  fontSize: 13,
                                                ),
                                              ),
                                              items: districtItems
                                                  .map(
                                                    (
                                                      d,
                                                    ) => DropdownMenuItem<String>(
                                                      value: d,
                                                      child: Text(
                                                        AppConstants.getDistrictNameAr(
                                                          d,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: AppFonts.cairo(
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                              validator: (val) =>
                                                  Validators.requiredField(
                                                    val,
                                                    context
                                                        .l10n
                                                        .addprop_district_field_name,
                                                  ),
                                              onChanged: (val) => setState(
                                                () => _districtController.text =
                                                    val ?? '',
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                context.l10n.addprop_address_details_label,
                                style: AppFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _addressController,
                                decoration: InputDecoration(
                                  hintText: context.l10n.addprop_address_hint,
                                ),
                              ),
                              const SizedBox(height: 18),
                              // Location picker — a large map with a fixed centre
                              // pin. Dragging the map under the pin is far easier
                              // than hitting a small point on a 220dp map.
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryMuted,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.pin_drop_rounded,
                                      color: AppColors.primaryInk,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      context.l10n.addprop_map_picker_label,
                                      style: AppFonts.cairo(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildLocationSummaryCard(context),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Section 4: Description & Photos
                          _buildSectionCard(
                            title:
                                context.l10n.addprop_section_description_photos,
                            icon: Icons.photo_library_outlined,
                            children: [
                              Text(
                                context.l10n.addprop_description_label,
                                style: AppFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 4,
                                validator: (val) => Validators.requiredField(
                                  val,
                                  context.l10n.addprop_description_field_name,
                                ),
                                decoration: InputDecoration(
                                  hintText:
                                      context.l10n.addprop_description_hint,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Photos picker
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      context.l10n.addprop_photos_label,
                                      style: AppFonts.cairo(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  TextButton.icon(
                                    onPressed: _pickImages,
                                    icon: const Icon(
                                      Icons.add_photo_alternate_outlined,
                                    ),
                                    label: Text(
                                      context.l10n.addprop_add_photos,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Preview list
                              if (_imageUrls.isNotEmpty ||
                                  _pendingImages.isNotEmpty)
                                SizedBox(
                                  height: 90,
                                  child: ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      ..._imageUrls.map(
                                        (url) => _buildImageThumbnail(
                                          url,
                                          isNetwork: true,
                                        ),
                                      ),
                                      ..._pendingImages.map(
                                        (file) => _buildImageThumbnail(
                                          file.path,
                                          isNetwork: false,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: AppColors.border,
                                      style: BorderStyle.solid,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      context.l10n.addprop_no_images_hint,
                                      style: AppFonts.cairo(
                                        color: AppColors.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Section 5: Contact Info & Pledge
                          _buildSectionCard(
                            title: context.l10n.addprop_section_contact_pledge,
                            icon: Icons.phone_callback_outlined,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_phone_label,
                                        ),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _phoneController,
                                          keyboardType: TextInputType.phone,
                                          validator: Validators.phone,
                                          decoration: const InputDecoration(
                                            hintText: '770000000',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _formLabel(
                                          context.l10n.addprop_whatsapp_label,
                                        ),
                                        const SizedBox(height: 6),
                                        TextFormField(
                                          controller: _whatsappController,
                                          keyboardType: TextInputType.phone,
                                          decoration: InputDecoration(
                                            hintText: context
                                                .l10n
                                                .addprop_whatsapp_hint,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Pledge Checkbox
                              CheckboxListTile(
                                value: _hasOwnershipPledge,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(
                                  context.l10n.addprop_pledge_text,
                                  style: AppFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                onChanged: (val) => setState(
                                  () => _hasOwnershipPledge = val ?? false,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Section: Contract Customization & Print
                          _buildSectionCard(
                            title: context.l10n.addprop_section_contract,
                            icon: Icons.description_outlined,
                            children: [
                              Text(
                                context.l10n.addprop_contract_intro,
                                style: AppFonts.cairo(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.edit_note_outlined),
                                label: Text(
                                  context.l10n.addprop_customize_contract,
                                ),
                                onPressed: () {
                                  final tempProp = Property(
                                    id:
                                        widget.propertyToEdit?.id ??
                                        'temp-${DateTime.now().millisecondsSinceEpoch}',
                                    ownerId:
                                        ref.read(authProvider).user?.id ??
                                        'owner',
                                    title:
                                        _titleController.text.trim().isNotEmpty
                                        ? _titleController.text.trim()
                                        : context.l10n.misc_listed_property,
                                    description: _descriptionController.text
                                        .trim(),
                                    dealType: _dealType,
                                    propertyTypeId: _propertyTypeId,
                                    city: _cityController.text.trim().isNotEmpty
                                        ? _cityController.text.trim()
                                        : 'صنعاء',
                                    district: _districtController.text.trim(),
                                    addressDetails: _addressController.text
                                        .trim(),
                                    price:
                                        double.tryParse(
                                          _priceController.text,
                                        ) ??
                                        0,
                                    currency: _currency,
                                    areaSqm:
                                        double.tryParse(_areaController.text) ??
                                        100,
                                    contactPhone: _phoneController.text.trim(),
                                    contactWhatsapp: _whatsappController.text
                                        .trim(),
                                    latitude: _savedPin?.latitude,
                                    longitude: _savedPin?.longitude,
                                    createdAt: DateTime.now(),
                                  );
                                  context.push('/contract', extra: tempProp);
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 30),

                          // Action Buttons: Save Draft vs Self-Review & Publish
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isSaving
                                      ? null
                                      : () =>
                                            _showSelfReviewModal(isDraft: true),
                                  child: Text(
                                    context.l10n.addprop_save_draft,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : () => _showSelfReviewModal(
                                          isDraft: false,
                                        ),
                                  icon: _isSaving
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            color: AppColors.textLight,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.send_outlined),
                                  label: Text(
                                    context.l10n.addprop_preview_publish,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const AppFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppColors.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: AppColors.primaryInk),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    title,
                    style: (textTheme.titleMedium ?? const TextStyle())
                        .copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildImageThumbnail(String source, {required bool isNetwork}) {
    return Container(
      width: 90,
      margin: const EdgeInsetsDirectional.only(start: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: isNetwork
          ? CachedNetworkImage(
              imageUrl: source,
              fit: BoxFit.cover,
              memCacheWidth: 180,
              placeholder: (_, __) => Container(
                color: AppColors.surfaceVariant,
                child: const Icon(Icons.image_outlined, size: 20),
              ),
              errorWidget: (_, __, ___) =>
                  const Icon(Icons.broken_image_outlined, size: 20),
            )
          : Center(child: Icon(Icons.image, color: AppColors.primaryInk)),
    );
  }
}
