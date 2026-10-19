import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/application/auth_providers.dart';

class ProfileDetails {
  final String fullName;
  final String fatherName;
  final String phoneNumber;
  final String email;
  final String? avatarUrl;

  const ProfileDetails({
    this.fullName = '',
    this.fatherName = '',
    this.phoneNumber = '',
    this.email = '',
    this.avatarUrl,
  });

  bool get isComplete =>
      fullName.trim().isNotEmpty &&
      phoneNumber.trim().isNotEmpty &&
      email.trim().isNotEmpty;
}

class ProfileDetailsState {
  final ProfileDetails details;
  final bool isLoading;
  final bool isSaving;
  final bool hasLoaded;
  final String? errorMessage;

  const ProfileDetailsState({
    this.details = const ProfileDetails(),
    this.isLoading = false,
    this.isSaving = false,
    this.hasLoaded = false,
    this.errorMessage,
  });

  bool get isComplete => details.isComplete;

  ProfileDetailsState copyWith({
    ProfileDetails? details,
    bool? isLoading,
    bool? isSaving,
    bool? hasLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProfileDetailsState(
      details: details ?? this.details,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final profileDetailsControllerProvider =
    NotifierProvider<ProfileDetailsController, ProfileDetailsState>(
  ProfileDetailsController.new,
);

class ProfileDetailsController extends Notifier<ProfileDetailsState> {
  final _picker = ImagePicker();

  @override
  ProfileDetailsState build() {
    ref.listen(authControllerProvider, (previous, next) {
      final previousUserId = previous?.valueOrNull?.id;
      final nextUserId = next.valueOrNull?.id;
      if (previousUserId != null && previousUserId != nextUserId) {
        state = const ProfileDetailsState();
      }
    });
    return const ProfileDetailsState();
  }

  Future<void> loadProfile() async {
    if (state.hasLoaded || state.isLoading) return;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await client
          .from('profiles')
          .select(
              'full_name, father_name, phone_number, contact_email, avatar_url')
          .eq('id', user.id)
          .single();

      state = state.copyWith(
        details: ProfileDetails(
          fullName: profile['full_name'] as String? ?? '',
          fatherName: profile['father_name'] as String? ?? '',
          phoneNumber: profile['phone_number'] as String? ?? user.phone ?? '',
          email: profile['contact_email'] as String? ?? user.email ?? '',
          avatarUrl: profile['avatar_url'] as String?,
        ),
        isLoading: false,
        hasLoaded: true,
        clearError: true,
      );
    } on PostgrestException catch (e) {
      state = state.copyWith(
          isLoading: false, hasLoaded: true, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        errorMessage: 'Could not load your profile.',
      );
    }
  }

  Future<void> saveProfile({
    required String fullName,
    required String fatherName,
    required String phoneNumber,
    required String email,
  }) async {
    final cleaned = ProfileDetails(
      fullName: fullName.trim(),
      fatherName: fatherName.trim(),
      phoneNumber: phoneNumber.trim(),
      email: email.trim(),
      avatarUrl: state.details.avatarUrl,
    );

    if (!cleaned.isComplete) {
      state = state.copyWith(
          errorMessage:
              'Please fill name, phone number, and email. Father name is optional.');
      return;
    }

    await _saveDetails(cleaned);
  }

  Future<void> pickAndUploadPhoto() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1200,
      );
      if (picked == null) return;

      state = state.copyWith(isSaving: true, clearError: true);
      final pickedExtension = picked.name.split('.').last.toLowerCase();
      final safeExtension = switch (picked.mimeType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => switch (pickedExtension) {
            'png' => 'png',
            'webp' => 'webp',
            _ => 'jpg',
          },
      };
      final contentType = switch (safeExtension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      final objectPath = '${user.id}/avatar.$safeExtension';

      await client.storage.from('profile-photos').uploadBinary(
            objectPath,
            await picked.readAsBytes(),
            fileOptions: FileOptions(contentType: contentType, upsert: true),
          );

      final avatarUrl =
          '${client.storage.from('profile-photos').getPublicUrl(objectPath)}?v=${DateTime.now().microsecondsSinceEpoch}';
      final updated = ProfileDetails(
        fullName: state.details.fullName,
        fatherName: state.details.fatherName,
        phoneNumber: state.details.phoneNumber,
        email: state.details.email,
        avatarUrl: avatarUrl,
      );
      await _saveDetails(updated);
    } on StorageException catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Could not upload the profile photo.',
      );
    }
  }

  Future<void> removeProfilePhoto() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final objectPath =
          _profilePhotoObjectPath(state.details.avatarUrl, user.id);
      if (objectPath != null) {
        await client.storage.from('profile-photos').remove([objectPath]);
      }

      await client
          .from('profiles')
          .update({'avatar_url': null}).eq('id', user.id);

      final details = ProfileDetails(
        fullName: state.details.fullName,
        fatherName: state.details.fatherName,
        phoneNumber: state.details.phoneNumber,
        email: state.details.email,
      );
      state = state.copyWith(
        details: details,
        isSaving: false,
        hasLoaded: true,
        clearError: true,
      );
    } on StorageException catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.message);
    } on PostgrestException catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Could not remove the profile photo.',
      );
    }
  }

  Future<void> _saveDetails(ProfileDetails details) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await client.from('profiles').update({
        'full_name': details.fullName,
        'father_name': details.fatherName,
        'phone_number': details.phoneNumber,
        'contact_email': details.email,
        'avatar_url': details.avatarUrl,
      }).eq('id', userId);

      state = state.copyWith(
        details: details,
        isSaving: false,
        hasLoaded: true,
        clearError: true,
      );
    } on PostgrestException catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Could not save your profile.',
      );
    }
  }
}

String? _profilePhotoObjectPath(String? avatarUrl, String userId) {
  if (avatarUrl == null || avatarUrl.isEmpty) return null;

  final uri = Uri.tryParse(avatarUrl);
  if (uri == null) return null;

  const bucketPath = '/storage/v1/object/public/profile-photos/';
  final bucketIndex = uri.path.indexOf(bucketPath);
  if (bucketIndex < 0) return null;

  final objectPath =
      Uri.decodeComponent(uri.path.substring(bucketIndex + bucketPath.length));
  final expectedPrefix = '$userId/avatar.';
  if (!objectPath.startsWith(expectedPrefix) ||
      !const {'jpg', 'png', 'webp'}.contains(objectPath.split('.').last)) {
    return null;
  }

  return objectPath;
}
