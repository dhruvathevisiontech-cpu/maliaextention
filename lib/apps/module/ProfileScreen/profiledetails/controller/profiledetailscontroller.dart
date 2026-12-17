import 'dart:convert';
import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/typo/appsnackbar.dart';

class Profiledetailscontroller extends GetxController {
  final ImagePicker _picker = ImagePicker();

  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );
  final RxString displayName = ''.obs;
  final RxString profileEmail = ''.obs;
  // Customer fields
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController dateOfBirthController = TextEditingController();

  // Reactive profile state
  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;
  final RxBool isUploadingPhoto = false.obs;

  final Rxn<File> profileImage = Rxn<File>();
  final RxString profileImageUrl = ''.obs;
  final Rxn<DateTime> selectedDateOfBirth = Rxn<DateTime>();

  bool removePhotoRequested = false;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  // --------------------------------------------------
  // LOAD PROFILE
  // --------------------------------------------------

  Future<void> loadProfile() async {
    isLoading.value = true;

    try {
      final callable = _functions.httpsCallable('getCustomerProfile');
      final result = await callable.call();

      final response = Map<String, dynamic>.from(result.data as Map);
      final customer = Map<String, dynamic>.from(
        response['customer'] as Map? ?? {},
      );
      final profile = Map<String, dynamic>.from(
        response['profile'] as Map? ?? {},
      );

      firstNameController.text = (customer['firstName'] ?? '').toString();

      lastNameController.text = (customer['lastName'] ?? '').toString();

      emailController.text = (customer['email'] ?? '').toString();
      displayName.value =
          '${firstNameController.text} ${lastNameController.text}'.trim();
      profileEmail.value = emailController.text;
      phoneController.text = (customer['phone'] ?? '').toString();

      profileImageUrl.value = (profile['profilePhotoUrl'] ?? '').toString();

      final dob = (profile['dateOfBirth'] ?? '').toString();

      if (dob.isNotEmpty) {
        final parsedDate = DateTime.tryParse(dob);

        if (parsedDate != null) {
          selectedDateOfBirth.value = parsedDate;
          _setDateOfBirthText(parsedDate);
        }
      } else {
        selectedDateOfBirth.value = null;
        dateOfBirthController.clear();
      }

      profileImage.value = null;
      removePhotoRequested = false;
    } on FirebaseFunctionsException catch (error) {
      _showMessage(
        'Unable to load profile',
        error.message ?? 'Please try again.',
      );
    } catch (error) {
      _showMessage(
        'Unable to load profile',
        'Something went wrong. Please try again.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  // --------------------------------------------------
  // IMAGE PICKER
  // --------------------------------------------------

  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1000,
        maxHeight: 1000,
      );

      if (pickedFile == null) return;

      final file = File(pickedFile.path);
      final fileSize = await file.length();

      if (fileSize > 4 * 1024 * 1024) {
        _showMessage(
          'Image too large',
          'Please select an image smaller than 4 MB.',
        );
        return;
      }

      profileImage.value = file;
      removePhotoRequested = false;
    } catch (error) {
      _showMessage('Image Picker', 'Unable to select image. Please try again.');
    }
  }


  Future<void> removeProfilePhoto() async {
    Get.back();

    if (isUploadingPhoto.value) return;

    try {
      isUploadingPhoto.value = true;

      debugPrint('[PROFILE PHOTO] Removal started');

      await _deleteSelectedPhoto();

      debugPrint('[PROFILE PHOTO] Removal successful');

      _showMessage(
        'Photo removed',
        'Your profile photo has been removed successfully.',
      );
    } on FirebaseFunctionsException catch (error) {
      debugPrint('[PROFILE PHOTO] Firebase error: ${error.code} - ${error.message}');

      _showMessage(
        'Unable to remove photo',
        error.message ?? 'Please try again.',
      );
    } catch (error) {
      debugPrint('[PROFILE PHOTO] Unexpected error: $error');

      _showMessage(
        'Unable to remove photo',
        'Something went wrong. Please try again.',
      );
    } finally {
      isUploadingPhoto.value = false;
      debugPrint('[PROFILE PHOTO] Loading stopped');
    }
  }


  void showImagePickerOptions() {
    Get.bottomSheet(
      Material(
        color: Colorstheam.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 25, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PROFILE PHOTO',
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: Colorstheam.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose an option to manage your profile picture.',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 12,
                  color: Colorstheam.grey,
                ),
              ),
              const SizedBox(height: 22),
              _photoOption(
                icon: Icons.camera_alt_outlined,
                title: 'Take a Photo',
                subtitle: 'Capture a new profile picture',
                onTap: () {
                  Get.back();
                  pickImage(ImageSource.camera);
                },
              ),
              Divider(color: Colorstheam.clusterwhite),
              _photoOption(
                icon: Icons.photo_library_outlined,
                title: 'Choose from Gallery',
                subtitle: 'Select a photo from your device',
                onTap: () {
                  Get.back();
                  pickImage(ImageSource.gallery);
                },
              ),
              if (profileImageUrl.value.isNotEmpty ||
                  profileImage.value != null) ...[
                Divider(color: Colorstheam.clusterwhite),
                _photoOption(
                  icon: Icons.delete_outline,
                  title: 'Remove Profile Photo',
                  subtitle: 'Remove your current profile picture',
                  onTap: removeProfilePhoto,
                  iconColor: Colorstheam.Racingred,
                ),
              ],
            ],
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _photoOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, size: 23, color: iconColor ?? Colorstheam.black),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Urbanist',
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: iconColor ?? Colorstheam.black,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontFamily: 'DMSans',
          fontSize: 11,
          color: Colorstheam.grey,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 13,
        color: Colorstheam.grey,
      ),
      onTap: onTap,
    );
  }

  // --------------------------------------------------
  // DATE OF BIRTH
  // --------------------------------------------------

  Future<void> selectDateOfBirth(BuildContext context) async {
    final now = DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate:
          selectedDateOfBirth.value ??
          DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colorstheam.nobelblack,
              onPrimary: Colorstheam.white,
              surface: Colorstheam.white,
              onSurface: Colorstheam.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      selectedDateOfBirth.value = pickedDate;
      _setDateOfBirthText(pickedDate);
    }
  }

  void _setDateOfBirthText(DateTime date) {
    dateOfBirthController.text =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _dateForBackend() {
    final date = selectedDateOfBirth.value;
    if (date == null) return '';

    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // --------------------------------------------------
  // UPLOAD / REMOVE PHOTO
  // --------------------------------------------------

  String _getImageMimeType(File file) {
    final extension = file.path.split('.').last.toLowerCase();

    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _uploadSelectedPhoto() async {
    final file = profileImage.value;
    if (file == null) return;

    isUploadingPhoto.value = true;

    try {
      final bytes = await file.readAsBytes();

      final callable = _functions.httpsCallable('uploadProfilePhoto');

      final result = await callable.call({
        'mimeType': _getImageMimeType(file),
        'base64Data': base64Encode(bytes),
      });

      final response = Map<String, dynamic>.from(result.data as Map);

      final returnedUrl =
          (response['profilePhotoUrl'] ?? response['secureUrl'] ?? '')
              .toString();

      if (returnedUrl.isNotEmpty) {
        profileImageUrl.value = returnedUrl;
      }

      profileImage.value = null;
      removePhotoRequested = false;
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  Future<void> _deleteSelectedPhoto() async {
    final callable = _functions.httpsCallable('deleteProfilePhoto');
    await callable.call();

    profileImageUrl.value = '';
    profileImage.value = null;
    removePhotoRequested = false;
  }

  // --------------------------------------------------
  // SAVE PROFILE
  // --------------------------------------------------


  Future<void> saveProfile() async {
    if (isSaving.value) return;

    final firstName = firstNameController.text.trim();
    final lastName = lastNameController.text.trim();
    final phone = phoneController.text.trim();

    // First and last names are required.
    if (firstName.length < 2 || lastName.length < 2) {
      _showMessage(
        'Invalid name',
        'Please enter your first name and last name.',
      );
      return;
    }

    // Phone number is optional.
    // Validate only when the user has entered a number.
    if (phone.isNotEmpty &&
        !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      _showMessage(
        'Invalid phone number',
        'Enter your phone number with country code, for example +14155552671.',
      );
      return;
    }

    isSaving.value = true;

    try {
      // Required profile fields.
      final Map<String, dynamic> updateData = {
        'firstName': firstName,
        'lastName': lastName,
        'dateOfBirth': _dateForBackend(),
      };

      // Include phone only when the user has entered one.
      // This prevents an empty value from overwriting existing data.
      if (phone.isNotEmpty) {
        updateData['phone'] = phone;
      }

      final updateCallable =
      _functions.httpsCallable('updateCustomerProfile');

      await updateCallable.call(updateData);

      // Save or remove profile photo separately.
      if (profileImage.value != null) {
        await _uploadSelectedPhoto();
      } else if (removePhotoRequested) {
        await _deleteSelectedPhoto();
      }
      displayName.value = '$firstName $lastName'.trim();

      _showMessage(
        'Profile updated',
        'Your profile details have been saved successfully.',
      );
    } on FirebaseFunctionsException catch (error) {
      _showMessage(
        'Unable to update profile',
        error.message ?? 'Please try again.',
      );
    } catch (error) {
      debugPrint('[PROFILE UPDATE] Error: $error');

      _showMessage(
        'Unable to update profile',
        'Your details may have been saved, but the photo update failed. Please reload and check your profile.',
      );
    } finally {
      isSaving.value = false;
    }
  }


  void _showMessage(String title, String message) {
    final isSuccess = title == 'Photo removed' || title == 'Profile updated';

    if (isSuccess) {
      AppSnackbar.success(message);
    } else {
      AppSnackbar.error(message);
    }
  }

  @override
  void onClose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    dateOfBirthController.dispose();
    super.onClose();
  }
}
