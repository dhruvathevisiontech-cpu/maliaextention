import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/apps/module/ProfileScreen/editaddress/controller/editaddresscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/saveaddress/controller/saveaddresscontroller.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/addresslist/controller/addresslistcontroller.dart';

class Addresslistview extends GetView<Addresslistcontroller> {
  const Addresslistview({super.key});

  @override
  Widget build(BuildContext context) {
    final Size screensize = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colorstheam.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colorstheam.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1.h),
            child: Container(
              height: 1.h,
              width: double.infinity,
              color: Colorstheam.clusterwhite,
            ),
          ),
          title: Padding(
            padding: EdgeInsets.only(left: screensize.width * 0.04),
            child: Row(
              children: <Widget>[
                _backButton(),
                SizedBox(width: 12.w),
                Text(
                  Apptext.addresstitle,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontFamily: "Urbanist",
                    fontWeight: FontWeight.bold,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            _headerIcon(
              icon: "asset/svg/search.svg",
              onTap: () {
                final bottomNav = Get.find<Bottomnavigationcontroller>();

                bottomNav.selectedIndex.value = 0;
                bottomNav.currentPage.value = PageType.search;
              },
            ),
            SizedBox(width: 16.w),

            Padding(
              padding: EdgeInsets.only(right: screensize.width * 0.04),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();

                  final bottomNav = Get.find<Bottomnavigationcontroller>();
                  bottomNav.selectedIndex.value = 0;
                  bottomNav.currentPage.value = PageType.viewcart;
                },
                child: Obx(() {
                  if (!Get.isRegistered<Cartcontroller>()) {
                    Get.put(Cartcontroller());
                  }
                  final cartController = Get.find<Cartcontroller>();
                  final quantity = cartController.totalQuantity;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      SvgPicture.asset(
                        "asset/svg/cart.svg",
                        height: 22.h,
                        width: 22.w,
                      ),

                      if (quantity > 0)
                        Positioned(
                          right: -9.w,
                          top: -8.h,
                          child: Container(
                            constraints: BoxConstraints(
                              minWidth: 17.w,
                              minHeight: 17.h,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 4.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colorstheam.nobelblack,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              quantity > 99 ? '99+' : quantity.toString(),
                              style: TextStyle(
                                fontFamily: "Urbanist",
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: Colorstheam.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),

        // ADDRESS LIST
        body: Obx(() {
          if (controller.isLoading.value) {
            return Center(
              child: SizedBox(
                width: 24.w,
                height: 24.w,
                child: CircularProgressIndicator(
                  color: Colorstheam.nobelblack,
                  strokeWidth: 1.5,
                ),
              ),
            );
          }

          if (controller.errorMessage.value.isNotEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 25.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      controller.errorMessage.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "Urbanist",
                        color: Colorstheam.grey,
                      ),
                    ),
                    SizedBox(height: 15.h),
                    GestureDetector(
                      onTap: controller.retryFetchAddresses,
                      child: Text(
                        "Try Again",
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontFamily: "Urbanist",
                          fontWeight: FontWeight.bold,
                          color: Colorstheam.nobelblack,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          if (controller.addresses.isEmpty) {
            return _emptyAddressView();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 0),
                child: Text(
                  Apptext.selectanaddress,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: "Urbanist",
                    fontWeight: FontWeight.bold,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 120.h),
                  itemCount: controller.addresses.length,
                  separatorBuilder: (context, index) {
                    return SizedBox(height: 14.h);
                  },
                  itemBuilder: (context, index) {
                    final Map<String, dynamic> address =
                    controller.addresses[index];

                    final String addressId =
                    (address['id'] ?? '').toString();

                    return Obx(() {
                      final bool selected =
                          controller.selectedAddress.value == index;

                      final bool isDeleting =
                          controller.isDeletingAddress.value &&
                              controller.deletingAddressId.value == addressId;

                      final bool isOperationInProgress =
                          controller.isDeletingAddress.value ||
                              controller.isUpdatingDefault.value ||
                              controller.isLoading.value;

                      return _addressCard(
                        address: address,
                        isSelected: selected,
                        isDeleting: isDeleting,
                        isOperationInProgress: isOperationInProgress,

                        onSelect: () {
                          if (isOperationInProgress) return;

                          controller.selectAddress(index);
                        },

                        onEdit: () {
                          if (isOperationInProgress) {
                            debugPrint(
                              '[ADDRESS QA] Edit blocked: Address operation in progress.',
                            );
                            return;
                          }

                          final Editaddresscontroller editController =
                          Get.isRegistered<Editaddresscontroller>()
                              ? Get.find<Editaddresscontroller>()
                              : Get.put(Editaddresscontroller());

                          editController.setAddressForEdit(address);

                          final bottomNav =
                          Get.find<Bottomnavigationcontroller>();

                          bottomNav.selectedIndex.value = 4;
                          bottomNav.currentPage.value = PageType.editaddress;
                        },

                        onDelete: () {
                          if (isOperationInProgress) {
                            debugPrint(
                              '[DELETE QA] Remove blocked: Address operation in progress.',
                            );
                            return;
                          }

                          debugPrint('[DELETE QA] Remove button tapped.');

                          _showDeleteDialog(context, addressId);
                        },
                      );
                    });
                  },
                ),
              ),
            ],
          );
        }),

        // ADD NEW ADDRESS BUTTON
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
            decoration: BoxDecoration(color: Colorstheam.white),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.lightImpact();

                debugPrint('[ADDRESS QA] Add New Address tapped.');

                // Reset the existing controller if already registered.
                if (Get.isRegistered<Saveaddresscontroller>()) {
                  Get.find<Saveaddresscontroller>().resetForm();

                  debugPrint('[ADDRESS QA] Existing address form cleared.');
                } else {
                  debugPrint('[ADDRESS QA] Fresh address controller will be initialized.');
                }
                final bottomNav = Get.find<Bottomnavigationcontroller>();

                bottomNav.selectedIndex.value = 4;
                bottomNav.currentPage.value = PageType.saveaddress;

                debugPrint('[ADDRESS QA] Navigating to Save Address screen.');
              },
              child: Container(
                width: double.infinity,
                height: 52.h,
                decoration: BoxDecoration(color: Colorstheam.nobelblack),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 25.w,
                      height: 25.h,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colorstheam.white.withValues(alpha: 0.12),
                      ),
                      child: SvgPicture.asset(
                        "asset/svg/plus.svg",
                        height: 5.h,
                        color: Colorstheam.clusterwhite,
                      ),
                    ),
                    SizedBox(width: 9.w),
                    Text(
                      Apptext.addnewaddress1,
                      style: TextStyle(
                        fontSize: 16.sp,
                        letterSpacing: 0.1,
                        fontFamily: "Urbanist",
                        fontWeight: FontWeight.bold,
                        color: Colorstheam.clusterwhite,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ADDRESS CARD
  Widget _addressCard({
    required Map<String, dynamic> address,
    required bool isSelected,
    required bool isDeleting,
    required bool isOperationInProgress,
    required VoidCallback onSelect,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final String locationDetails =
        [address["city"], address["state"], address["pincode"]]
            .where(
              (value) => value != null && value.toString().trim().isNotEmpty,
            )
            .join(", ");

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        onSelect();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isSelected
              ? Colorstheam.nobelblack.withValues(alpha: 0.035)
              : Colorstheam.white,
          border: Border.all(
            color: isSelected
                ? Colorstheam.nobelblack
                : Colorstheam.clusterwhite,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colorstheam.nobelblack.withValues(alpha: 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _addressTypeBadge(address["type"] ?? "ADDRESS"),
                const Spacer(),
                if (address["isDefault"] == true) _defaultBadge(),
                SizedBox(width: 10.w),
                _selectionIndicator(isSelected: isSelected),
              ],
            ),
            SizedBox(height: 18.h),
            Text(
              address["name"] ?? "",
              style: TextStyle(
                fontSize: 18.sp,
                fontFamily: "Urbanist",
                fontWeight: FontWeight.bold,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 7.h),
            Text(
              address["address"] ?? "",
              style: TextStyle(
                height: 1.4,
                fontSize: 14.5.sp,
                fontFamily: "Urbanist",
                fontWeight: FontWeight.w500,
                color: Colorstheam.nobelblack,
              ),
            ),

            if (address["address2"] != null &&
                address["address2"].toString().trim().isNotEmpty) ...[
              SizedBox(height: 3.h),
              Text(
                address["address2"],
                style: TextStyle(
                  height: 1.4,
                  fontSize: 14.sp,
                  fontFamily: "Urbanist",
                  color: Colorstheam.grey,
                ),
              ),
            ],
            if (locationDetails.isNotEmpty) ...[
              SizedBox(height: 3.h),
              Text(
                locationDetails,
                style: TextStyle(
                  height: 1.4,
                  fontSize: 14.sp,
                  fontFamily: "Urbanist",
                  fontWeight: FontWeight.w400,
                  color: Colorstheam.grey,
                ),
              ),
            ],
            SizedBox(height: 3.h),
            Text(
              address["country"] ?? "",
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: "Urbanist",
                fontWeight: FontWeight.w400,
                color: Colorstheam.grey,
              ),
            ),

            if (address["phone"] != null &&
                address["phone"].toString().trim().isNotEmpty) ...[
              SizedBox(height: 3.h),
              Text(
                "${address["dialCode"] ?? ""} ${address["phone"]}",
                style: TextStyle(
                  fontSize: 13.sp,
                  fontFamily: "Urbanist",
                  color: Colorstheam.grey,
                ),
              ),
            ],
            SizedBox(height: 9.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 15.sp,
                      color: Colorstheam.grey,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      "Set as default",
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontFamily: "Urbanist",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ],
                ),

                SizedBox(
                  height: 25.h,
                  child: Transform.scale(
                    scale: 0.75,
                    alignment: Alignment.centerRight,
                    child: Switch.adaptive(
                      value: address["isDefault"] == true,
                      activeTrackColor: Colorstheam.nobelblack,
                      inactiveTrackColor: Colorstheam.lightgrey,

                      onChanged: isOperationInProgress ||
                          address["isDefault"] == true
                          ? null
                          : (value) {
                        if (value) {
                          HapticFeedback.lightImpact();

                          final index = controller.addresses.indexWhere(
                                (item) => item["id"] == address["id"],
                          );

                          if (index != -1) {
                            controller.setDefaultAddress(index);
                          }
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            Container(
              height: 1,
              width: double.infinity,
              color: Colorstheam.clusterwhite,
            ),
            SizedBox(height: 12.h),
            Row(
              children: <Widget>[
                Expanded(
                  child: _addressAction(
                    title: "Edit Address",
                    onTap: onEdit,
                    isDisabled: isOperationInProgress,
                  ),
                ),

                Container(
                  width: 1,
                  height: 20.h,
                  color: Colorstheam.clusterwhite,
                ),

                Expanded(
                  child: _addressAction(
                    title: "Remove",
                    isDelete: true,
                    isLoading: isDeleting,
                    isDisabled: isOperationInProgress,
                    onTap: onDelete,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // SELECTED ADDRESS INDICATOR
  Widget _selectionIndicator({required bool isSelected}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 22.w,
      height: 22.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? Colorstheam.nobelblack : Colorstheam.white,
        border: Border.all(
          color: isSelected ? Colorstheam.nobelblack : Colorstheam.grey,
          width: 1.5,
        ),
      ),
      child: isSelected
          ? Icon(Icons.check, size: 14.sp, color: Colorstheam.white)
          : null,
    );
  }

  // ADDRESS TYPE BADGE
  Widget _addressTypeBadge(String type) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
      decoration: BoxDecoration(color: Colorstheam.nobelblack),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          fontFamily: "Urbanist",
          fontSize: 9.5.sp,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Colorstheam.white,
        ),
      ),
    );
  }

  // DEFAULT BADGE
  Widget _defaultBadge() {
    return Text(
      "DEFAULT",
      style: TextStyle(
        fontSize: 9.5.sp,
        letterSpacing: 0.7,
        fontFamily: "Urbanist",
        fontWeight: FontWeight.w700,
        color: Colorstheam.grey,
      ),
    );
  }

  // ADDRESS ACTION BUTTON
  Widget _addressAction({
    required String title,
    required VoidCallback onTap,
    bool isDelete = false,
    bool isLoading = false,
    bool isDisabled = false,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 32.h,
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5.sp,
              fontFamily: "Urbanist",
              fontWeight: FontWeight.w600,
              color: isDelete ? Colors.grey.shade600 : Colorstheam.nobelblack,
            ),
          ),
        ),
      ),
    );
  }

  // EMPTY ADDRESS VIEW
  Widget _emptyAddressView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 35.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 74.w,
              height: 74.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colorstheam.clusterwhite,
              ),
              child: Icon(
                Icons.location_on_outlined,
                size: 34.sp,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              "No saved addresses",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: "Urbanist",
                fontSize: 19.sp,
                fontWeight: FontWeight.w700,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              "Add your address for a faster and easier checkout experience.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: "Urbanist",
                fontSize: 13.sp,
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade600,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // DELETE CONFIRMATION BOTTOM SHEET

  Future<void> _showDeleteDialog(
      BuildContext context,
      String addressId,
      ) async {
    if (controller.isDeletingAddress.value ||
        controller.isUpdatingDefault.value ||
        controller.isLoading.value) {
      debugPrint(
        '[DELETE QA] Confirmation blocked: Address operation in progress.',
      );
      return;
    }

    if (addressId.isEmpty) {
      debugPrint('[DELETE QA] Confirmation blocked: Missing address ID.');
      return;
    }

    debugPrint('[DELETE QA] ========== CONFIRMATION START ==========');
    debugPrint('[DELETE QA] Address ID available: true');
    debugPrint('[DELETE QA] Opening remove confirmation bottom sheet.');

    bool decisionMade = false;

    final bool? confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,

      builder: (sheetContext) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            20.w,
            20.h,
            20.w,
            25.h,
          ),
          decoration: BoxDecoration(
            color: Colorstheam.white,
          ),

          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 38.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colorstheam.clusterwhite,
                  ),
                ),

                SizedBox(height: 22.h),

                Text(
                  "Remove Address?",
                  style: TextStyle(
                    fontFamily: "Urbanist",
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.nobelblack,
                  ),
                ),

                SizedBox(height: 8.h),

                Text(
                  "Are you sure you want to remove this address?",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: "Urbanist",
                    fontSize: 13.sp,
                    color: Colors.grey.shade600,
                    height: 1.4,
                  ),
                ),

                SizedBox(height: 24.h),

                Row(
                  children: <Widget>[
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,

                        onTap: () {
                          if (decisionMade) return;

                          decisionMade = true;

                          HapticFeedback.lightImpact();

                          debugPrint(
                            '[DELETE QA] Cancel button tapped.',
                          );

                          Navigator.of(sheetContext).pop(false);
                        },

                        child: Container(
                          height: 50.h,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colorstheam.clusterwhite,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              "Cancel",
                              style: TextStyle(
                                fontFamily: "Urbanist",
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                color: Colorstheam.nobelblack,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(width: 12.w),

                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,

                        onTap: () {
                          if (decisionMade) return;

                          decisionMade = true;

                          HapticFeedback.lightImpact();

                          debugPrint(
                            '[DELETE QA] Confirm Remove button tapped.',
                          );

                          Navigator.of(sheetContext).pop(true);
                        },

                        child: Container(
                          height: 50.h,
                          decoration: BoxDecoration(
                            color: Colorstheam.nobelblack,
                          ),
                          child: Center(
                            child: Text(
                              "Remove",
                              style: TextStyle(
                                fontFamily: "Urbanist",
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                color: Colorstheam.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    // Cancelled or dismissed without confirmation.
    if (confirmed != true) {
      debugPrint('[DELETE QA] Address removal cancelled.');
      debugPrint('[DELETE QA] No deletion request executed.');
      debugPrint('[DELETE QA] Address count: ${controller.addresses.length}');
      debugPrint('[DELETE QA] ========== CONFIRMATION END ==========');
      return;
    }

    if (!context.mounted) {
      debugPrint('[DELETE QA] Confirmation ignored: Screen unavailable.');
      return;
    }

    if (controller.isDeletingAddress.value ||
        controller.isUpdatingDefault.value ||
        controller.isLoading.value) {
      debugPrint('[DELETE QA] Delete blocked: Address operation in progress.');
      return;
    }

    // Resolve the current index using the original Shopify address ID.
    final int currentIndex = controller.addresses.indexWhere(
          (address) => address['id']?.toString() == addressId,
    );

    if (currentIndex == -1) {
      debugPrint('[DELETE QA] Delete blocked: Address no longer available.');

      Get.snackbar(
        'Error',
        'This address is no longer available.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

      return;
    }

    debugPrint('[DELETE QA] Address removal confirmed.');
    debugPrint('[DELETE QA] Address resolved using Shopify ID.');
    debugPrint('[DELETE QA] Current address index: $currentIndex');
    debugPrint('[DELETE QA] ========== CONFIRMATION END ==========');

    await controller.deleteAddress(currentIndex);
  }


  // BACK BUTTON
  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();

        final Bottomnavigationcontroller bottomNav =
            Get.find<Bottomnavigationcontroller>();

        bottomNav.selectedIndex.value = 4;
        bottomNav.currentPage.value = PageType.profile;
      },
      child: Container(
        width: 32.w,
        height: 32.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colorstheam.nobelblack,
        ),
        child: Center(
          child: SvgPicture.asset(
            "asset/svg/arrowleft.svg",
            width: 10.w,
            height: 10.h,
          ),
        ),
      ),
    );
  }

  // HEADER ICON
  Widget _headerIcon({required String icon, VoidCallback? onTap}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 22.w,
        height: 22.w,
        child: SvgPicture.asset(icon, width: 22.w, height: 22.h),
      ),
    );
  }
}
