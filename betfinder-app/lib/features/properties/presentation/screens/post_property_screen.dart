import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../location/application/location_providers.dart';
import '../../../location/data/ethiopia_location_options.dart';
import '../../../location/domain/entities/ethiopian_location.dart';
import '../../../location/presentation/widgets/location_picker.dart';
import '../../application/property_listings_provider.dart';
import '../../data/services/property_translation_service.dart';
import '../../domain/entities/property_listing.dart';

class PostPropertyScreen extends ConsumerStatefulWidget {
  const PostPropertyScreen({super.key});

  @override
  ConsumerState<PostPropertyScreen> createState() => _PostPropertyScreenState();
}

class _PostPropertyScreenState extends ConsumerState<PostPropertyScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _descriptionAmController = TextEditingController();
  final _priceController = TextEditingController();
  final _bedroomsController = TextEditingController(text: '1');
  final _bathroomsController = TextEditingController(text: '1');
  final _areaController = TextEditingController();
  final _floorController = TextEditingController(text: '1');
  final _contactNameController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _contactTelegramController = TextEditingController();
  final _picker = ImagePicker();

  ListingPurpose _purpose = ListingPurpose.rent;
  PropertyType _type = PropertyType.apartment;
  FurnishingStatus _furnishingStatus = FurnishingStatus.unfurnished;
  EthiopianLocation? _propertyLocation;
  final List<_PickedHousePhoto> _photos = [];
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(locationControllerProvider.notifier).loadSavedLocation(),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _descriptionAmController.dispose();
    _priceController.dispose();
    _bedroomsController.dispose();
    _bathroomsController.dispose();
    _areaController.dispose();
    _floorController.dispose();
    _contactNameController.dispose();
    _contactPhoneController.dispose();
    _contactEmailController.dispose();
    _contactTelegramController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final savedLocation =
        ref.watch(locationControllerProvider).selectedLocation;
    final regionOptions =
        ref.watch(ethiopiaRegionOptionsProvider).valueOrNull ?? ethiopiaRegions;
    final location =
        _propertyLocation ?? savedLocation ?? ethiopiaLocationOptions.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Post property')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            _IntroCard(locationLabel: '${location.city}, ${location.region}'),
            const SizedBox(height: 14),
            _PhotoPickerSection(
              photos: _photos,
              isSubmitting: _isSubmitting,
              onAddFromCamera: () => _pickPhoto(ImageSource.camera),
              onAddFromGallery: () => _pickPhoto(ImageSource.gallery),
              onRemove: (index) => setState(() => _photos.removeAt(index)),
            ),
            const SizedBox(height: 14),
            _PropertyLocationSection(
              selected: location,
              regionOptions: regionOptions,
              isSubmitting: _isSubmitting,
              onChanged: (newLocation) {
                setState(() {
                  _propertyLocation = newLocation;
                  _errorMessage = null;
                });
              },
            ),
            const SizedBox(height: 14),
            _FormCard(
              children: [
                TextField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Property title',
                    hintText: 'Example: 2BR apartment near Bole',
                    prefixIcon: Icon(Icons.title),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Tell renters or buyers about the home.',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionAmController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Amharic description',
                    hintText: 'የቤቱን መግለጫ በአማርኛ ይጻፉ።',
                    prefixIcon: Icon(Icons.translate),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<ListingPurpose>(
                        initialValue: _purpose,
                        decoration: const InputDecoration(labelText: 'Purpose'),
                        items: ListingPurpose.values
                            .map((purpose) => DropdownMenuItem(
                                  value: purpose,
                                  child: Text(purpose.label),
                                ))
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (purpose) =>
                                setState(() => _purpose = purpose ?? _purpose),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<PropertyType>(
                        initialValue: _type,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: PropertyType.values
                            .map((type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type.label,
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (type) => setState(() => _type = type ?? _type),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Price in ETB',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bedroomsController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Bedrooms'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _bathroomsController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Bathrooms'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _areaController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Area in square meters',
                    prefixIcon: Icon(Icons.square_foot_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<FurnishingStatus>(
                        initialValue: _furnishingStatus,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Furnishing'),
                        items: FurnishingStatus.values
                            .map((status) => DropdownMenuItem(
                                  value: status,
                                  child: Text(status.label,
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (status) => setState(() => _furnishingStatus =
                                status ?? _furnishingStatus),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _floorController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Floor level'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text('Seller contact',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(
                  controller: _contactNameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Contact name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contactPhoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Contact phone',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contactEmailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Contact email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contactTelegramController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Telegram username',
                    prefixIcon: Icon(Icons.send_outlined),
                  ),
                ),
              ],
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              _StatusBanner(
                message: _errorMessage!,
                color: context.colors.danger,
                backgroundColor: context.colors.dangerPale,
                icon: Icons.error_outline,
              ),
            ],
            if (_successMessage != null) ...[
              const SizedBox(height: 12),
              _StatusBanner(
                message: _successMessage!,
                color: context.colors.success,
                backgroundColor: context.colors.successPale,
                icon: Icons.check_circle_outline,
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                  _isSubmitting ? 'Uploading property...' : 'Submit property'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    setState(() {
      _photos.add(_PickedHousePhoto(bytes: bytes));
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final price = int.tryParse(_priceController.text.trim());
    final bedrooms = int.tryParse(_bedroomsController.text.trim()) ?? 0;
    final bathrooms = int.tryParse(_bathroomsController.text.trim()) ?? 0;
    final area = int.tryParse(_areaController.text.trim());
    final floor = int.tryParse(_floorController.text.trim()) ?? 0;
    var descriptionEn = _descriptionController.text.trim();
    var descriptionAm = _descriptionAmController.text.trim();
    final location = _propertyLocation ??
        ref.read(locationControllerProvider).selectedLocation ??
        ethiopiaLocationOptions.first;
    final client = ref.read(supabaseClientProvider);
    final userId = client.auth.currentUser?.id;

    if (userId == null) {
      setState(() =>
          _errorMessage = 'Please sign in again before posting a property.');
      return;
    }
    if (title.isEmpty ||
        price == null ||
        price <= 0 ||
        area == null ||
        area <= 0) {
      setState(() =>
          _errorMessage = 'Fill title, price, and area with valid values.');
      return;
    }
    if (_contactNameController.text.trim().isEmpty ||
        _contactPhoneController.text.trim().isEmpty) {
      setState(
          () => _errorMessage = 'Seller contact name and phone are required.');
      return;
    }
    if (_photos.isEmpty) {
      setState(
          () => _errorMessage = 'Upload at least one real photo of the house.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      if (descriptionEn.isEmpty && descriptionAm.isNotEmpty) {
        descriptionEn =
            await ref.read(propertyTranslationServiceProvider).translate(
                  text: descriptionAm,
                  sourceLanguage: 'am',
                  targetLanguage: 'en',
                );
      }
      if (descriptionAm.isEmpty && descriptionEn.isNotEmpty) {
        descriptionAm =
            await ref.read(propertyTranslationServiceProvider).translate(
                  text: descriptionEn,
                  sourceLanguage: 'en',
                  targetLanguage: 'am',
                );
      }

      final property = await client
          .from('properties')
          .insert({
            'owner_id': userId,
            'purpose': _purpose.databaseValue,
            'type': _type.databaseValue,
            'title': title,
            'description':
                descriptionEn.isNotEmpty ? descriptionEn : descriptionAm,
            'description_en': descriptionEn,
            'description_am': descriptionAm,
            'price_etb': price,
            'bedrooms': bedrooms,
            'bathrooms': bathrooms,
            'area_square_meters': area,
            'furnishing_status': _furnishingStatus.databaseValue,
            'floor_level': floor,
            'contact_name': _contactNameController.text.trim(),
            'contact_phone': _contactPhoneController.text.trim(),
            'contact_email': _contactEmailController.text.trim(),
            'contact_telegram': _contactTelegramController.text.trim(),
            'country': 'Ethiopia',
            'region': location.region,
            'city': location.city,
            'subcity': location.subcity,
            'woreda': location.woreda,
            'is_available': true,
          })
          .select('id')
          .single();
      final propertyId = property['id'] as String;

      for (var i = 0; i < _photos.length; i++) {
        final photo = _photos[i];
        final path =
            '$userId/$propertyId/${DateTime.now().microsecondsSinceEpoch}_$i.jpg';
        await client.storage.from('property-photos').uploadBinary(
              path,
              photo.bytes,
              fileOptions:
                  const FileOptions(contentType: 'image/jpeg', upsert: true),
            );
        final url = client.storage.from('property-photos').getPublicUrl(path);
        await client.from('property_photos').insert({
          'property_id': propertyId,
          'owner_id': userId,
          'url': url,
          'storage_path': path,
          'sort_order': i,
        });
      }

      await client.rpc(
        'submit_property_for_review',
        params: {'p_property_id': propertyId},
      );
      ref.invalidate(propertyListingsProvider);

      setState(() {
        _successMessage =
            'Property submitted for review. It will appear publicly after approval.';
        _photos.clear();
        _titleController.clear();
        _descriptionController.clear();
        _descriptionAmController.clear();
        _priceController.clear();
        _areaController.clear();
        _contactNameController.clear();
        _contactPhoneController.clear();
        _contactEmailController.clear();
        _contactTelegramController.clear();
      });
    } on PostgrestException catch (e) {
      setState(() => _errorMessage = e.message);
    } on StorageException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (_) {
      setState(() =>
          _errorMessage = 'Could not submit the property. Please try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _IntroCard extends StatelessWidget {
  final String locationLabel;

  const _IntroCard({required this.locationLabel});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      color: context.colors.primaryPale.withValues(alpha: isDark ? 0.42 : 0.70),
      border: Border.all(
        color: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.78),
      ),
      child: Row(
        children: [
          Icon(Icons.add_home_work_outlined,
              color: context.colors.primary, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create a listing',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(
                  'Location: $locationLabel. Change it in Profile settings if needed.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PropertyLocationSection extends StatelessWidget {
  final EthiopianLocation selected;
  final List<EthiopiaRegionOption> regionOptions;
  final bool isSubmitting;
  final ValueChanged<EthiopianLocation> onChanged;

  const _PropertyLocationSection({
    required this.selected,
    required this.regionOptions,
    required this.isSubmitting,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _FormCard(
      children: [
        Row(
          children: [
            Icon(Icons.location_on_outlined, color: context.colors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Property location',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Choose where this house is located. For example: Addis Ababa > Bole > Woreda, or Oromia > Adama > Woreda.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        AbsorbPointer(
          absorbing: isSubmitting,
          child: Opacity(
            opacity: isSubmitting ? 0.62 : 1,
            child: ManualLocationPicker(
              selected: selected,
              regionOptions: regionOptions,
              onChanged: onChanged,
              showTitle: false,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoPickerSection extends StatelessWidget {
  final List<_PickedHousePhoto> photos;
  final bool isSubmitting;
  final VoidCallback onAddFromCamera;
  final VoidCallback onAddFromGallery;
  final ValueChanged<int> onRemove;

  const _PhotoPickerSection({
    required this.photos,
    required this.isSubmitting,
    required this.onAddFromCamera,
    required this.onAddFromGallery,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return _FormCard(
      children: [
        Row(
          children: [
            Icon(Icons.photo_camera_outlined, color: context.colors.primary),
            const SizedBox(width: 8),
            Text('House photos',
                style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'At least one clear house photo is required before submitting.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: isSubmitting ? null : onAddFromCamera,
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isSubmitting ? null : onAddFromGallery,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
        if (photos.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.s),
                      child: Image.memory(
                        photos[index].bytes,
                        width: 126,
                        height: 104,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: IconButton.filled(
                        onPressed: isSubmitting ? null : () => onRemove(index),
                        icon: const Icon(Icons.close, size: 16),
                        style: IconButton.styleFrom(
                          fixedSize: const Size(28, 28),
                          minimumSize: const Size(28, 28),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  final List<Widget> children;

  const _FormCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final String message;
  final Color color;
  final Color backgroundColor;
  final IconData icon;

  const _StatusBanner({
    required this.message,
    required this.color,
    required this.backgroundColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.s),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickedHousePhoto {
  final Uint8List bytes;

  const _PickedHousePhoto({required this.bytes});
}

extension on ListingPurpose {
  String get label {
    return switch (this) {
      ListingPurpose.rent => 'For rent',
      ListingPurpose.sale => 'For sale',
    };
  }

  String get databaseValue {
    return switch (this) {
      ListingPurpose.rent => 'rent',
      ListingPurpose.sale => 'sale',
    };
  }
}

extension on PropertyType {
  String get label {
    return switch (this) {
      PropertyType.apartment => 'Apartment',
      PropertyType.villa => 'Villa',
      PropertyType.house => 'House',
      PropertyType.condominium => 'Condominium',
      PropertyType.sharedHouse => 'Shared house',
      PropertyType.commercial => 'Commercial',
      PropertyType.office => 'Office',
      PropertyType.land => 'Land',
    };
  }

  String get databaseValue {
    return switch (this) {
      PropertyType.apartment => 'apartment',
      PropertyType.villa => 'villa',
      PropertyType.house => 'house',
      PropertyType.condominium => 'condominium',
      PropertyType.sharedHouse => 'shared_house',
      PropertyType.commercial => 'commercial',
      PropertyType.office => 'office',
      PropertyType.land => 'land',
    };
  }
}

extension on FurnishingStatus {
  String get label {
    return switch (this) {
      FurnishingStatus.furnished => 'Furnished',
      FurnishingStatus.semiFurnished => 'Semi furnished',
      FurnishingStatus.unfurnished => 'Normal',
    };
  }

  String get databaseValue {
    return switch (this) {
      FurnishingStatus.furnished => 'furnished',
      FurnishingStatus.semiFurnished => 'semi_furnished',
      FurnishingStatus.unfurnished => 'unfurnished',
    };
  }
}
