// ignore_for_file: prefer_const_constructors_in_immutables
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/apps/module/ProfileScreen/addresslist/controller/addresslistcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/editaddress/controller/editaddresscontroller.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:country_picker/country_picker.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/animation/textselect.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';

class Editaddressview extends GetView<Editaddresscontroller> {
  const Editaddressview({super.key});
  void _showCountryPicker() {
    if (controller.isSaving.value) return;
    FocusManager.instance.primaryFocus?.unfocus();
    showCountryPicker(
      context: Get.context!,
      showPhoneCode: false,
      onSelect: (Country country) {
        controller.selectCountry(country);
      },
    );
  }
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
                  "Edit Address",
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
                HapticFeedback.lightImpact();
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
                    children: [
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
        body: SingleChildScrollView(
          child: Form(
            key: controller.formKey,
            child: Column(
              children: <Widget>[
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "Country/region",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: screensize.width * 0.04,
                  ),
                  child: Obx(
                    () => GestureDetector(
                      onTap: _showCountryPicker,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 13.h,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colorstheam.clusterwhite),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                controller.selectedCountryName.value.isEmpty
                                    ? "Select Country"
                                    : controller.selectedCountryName.value,
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  fontFamily: "DMSans",
                                  fontWeight: FontWeight.w400,
                                  color:
                                  controller.selectedCountryName.value.isEmpty
                                      ? Colorstheam.grey
                                      : Colorstheam.nobelblack,
                                ),
                              ),
                            ),
                            SvgPicture.asset(
                              "asset/svg/arrowdown.svg",
                              color: Colorstheam.nobelblack,
                              width: 20.w,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "FirstName",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Padding(
                  padding: EdgeInsets.only(
                    left: screensize.width * 0.04,
                    right: screensize.width * 0.04,
                  ),
                  child: TextFormField(
                    controller: controller.firstNameController,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    cursorColor: Colorstheam.nobelblack,
                    cursorErrorColor: Colorstheam.red,
                    selectionControls: Textselect(),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Please enter your first name";
                      }
                      if (value.trim().length < 2) {
                        return "First name must be at least 2 characters";
                      }
                      return null;
                    },
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w400,
                      color: Colorstheam.nobelblack,
                    ),
                    decoration: InputDecoration(
                      hintText: "First Name",
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w400,
                        color: Colorstheam.lightgrey,
                      ),
                      errorStyle: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "DMSans",
                        color: Colorstheam.red,
                        fontWeight: FontWeight.w100,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.clusterwhite,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "LastName",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Padding(
                  padding: EdgeInsets.only(
                    left: screensize.width * 0.04,
                    right: screensize.width * 0.04,
                  ),
                  child: TextFormField(
                    controller: controller.lastNameController,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    cursorColor: Colorstheam.nobelblack,
                    cursorErrorColor: Colorstheam.red,
                    selectionControls: Textselect(),
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w400,
                      color: Colorstheam.nobelblack,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Please enter your last name";
                      }
                      if (value.trim().length < 2) {
                        return "Last name must be at least 2 characters";
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: "Last Name",
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w400,
                        color: Colorstheam.lightgrey,
                      ),
                      errorStyle: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "DMSans",
                        color: Colorstheam.red,
                        fontWeight: FontWeight.w100,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.clusterwhite,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "Company",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Padding(
                  padding: EdgeInsets.only(
                    left: screensize.width * 0.04,
                    right: screensize.width * 0.04,
                  ),
                  child: TextFormField(
                    controller: controller.companyController,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    cursorColor: Colorstheam.nobelblack,
                    cursorErrorColor: Colorstheam.red,
                    selectionControls: Textselect(),
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w400,
                      color: Colorstheam.nobelblack,
                    ),
                    decoration: InputDecoration(
                      hintText: "Company",
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w400,
                        color: Colorstheam.lightgrey,
                      ),
                      errorStyle: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "DMSans",
                        color: Colorstheam.red,
                        fontWeight: FontWeight.w100,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.clusterwhite,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "Address",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Padding(
                  padding: EdgeInsets.only(
                    left: screensize.width * 0.04,
                    right: screensize.width * 0.04,
                  ),
                  child: TextFormField(
                    controller: controller.addressController,
                    keyboardType: TextInputType.streetAddress,
                    cursorColor: Colorstheam.nobelblack,
                    cursorErrorColor: Colorstheam.red,
                    textInputAction: TextInputAction.next,
                    onChanged: controller.searchAddress,
                    selectionControls: Textselect(),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Please select your address";
                      }

                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: "Search your address",
                      prefixIconConstraints: BoxConstraints(
                        minWidth: 0,
                        minHeight: 0,
                      ),
                      prefixIcon: Padding(
                        padding: EdgeInsets.only(left: 14.w, right: 8.w),
                        child: SvgPicture.asset(
                          "asset/svg/location.svg",
                          width: 17.w,
                          height: 17.w,
                        ),
                      ),
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w400,
                        color: Colorstheam.lightgrey,
                      ),
                      errorStyle: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "DMSans",
                        color: Colorstheam.red,
                        fontWeight: FontWeight.w100,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.clusterwhite,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                Obx(() {
                  if (controller.isFetchingPlaceDetails.value ||
                      controller.isSearching.value) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      child: Center(
                        child: SizedBox(
                          height: 18.h,
                          width: 18.w,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                      ),
                    );
                  }

                  if (controller.addressSuggestions.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    margin: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                      top: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colorstheam.white,
                      border: Border.all(color: Colorstheam.clusterwhite),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controller.addressSuggestions.length,
                      separatorBuilder: (context, index) {
                        return Divider(
                          height: 1.h,
                          color: Colorstheam.clusterwhite,
                        );
                      },
                      itemBuilder: (context, index) {
                        final address = controller.addressSuggestions[index];

                        return InkWell(
                          onTap: () async {
                            HapticFeedback.lightImpact();
                            FocusScope.of(context).unfocus();
                            debugPrint(
                              '[EDIT ADDRESS QA] Autocomplete suggestion tapped.',
                            );
                            await controller.selectAddress(address);
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 12.h,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 20.sp,
                                  color: Colors.grey.shade600,
                                ),

                                SizedBox(width: 10.w),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        address["address"] ?? "",
                                        style: TextStyle(
                                          fontSize: 14.sp,
                                          fontFamily: "DMSans",
                                          fontWeight: FontWeight.w600,
                                          color: Colorstheam.nobelblack,
                                        ),
                                      ),
                                      SizedBox(height: 3.h),
                                      Text(
                                        address["location"] ?? "",
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          fontFamily: "DMSans",
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "Apartment, suite, etc",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Padding(
                  padding: EdgeInsets.only(
                    left: screensize.width * 0.04,
                    right: screensize.width * 0.04,
                  ),
                  child: TextFormField(
                    selectionControls: Textselect(),
                    keyboardType: TextInputType.name,
                    cursorErrorColor: Colorstheam.red,
                    cursorColor: Colorstheam.nobelblack,
                    textInputAction: TextInputAction.next,
                    controller: controller.apartmentController,
                    textCapitalization: TextCapitalization.words,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w400,
                      color: Colorstheam.nobelblack,
                    ),
                    decoration: InputDecoration(
                      hintText: "Apartment, suite, etc",
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w400,
                        color: Colorstheam.lightgrey,
                      ),
                      errorStyle: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "DMSans",
                        color: Colorstheam.red,
                        fontWeight: FontWeight.w100,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.clusterwhite,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "City",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Padding(
                  padding: EdgeInsets.only(
                    left: screensize.width * 0.04,
                    right: screensize.width * 0.04,
                  ),
                  child: TextFormField(
                    selectionControls: Textselect(),
                    keyboardType: TextInputType.text,
                    cursorErrorColor: Colorstheam.red,
                    cursorColor: Colorstheam.nobelblack,
                    controller: controller.cityController,
                    readOnly: true,
                    showCursor: false,
                    enableInteractiveSelection: false,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Please enter your city";
                      }
                      return null;
                    },
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w400,
                      color: Colorstheam.nobelblack,
                    ),
                    decoration: InputDecoration(
                      hintText: "City",
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      hintStyle: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w400,
                        color: Colorstheam.lightgrey,
                      ),
                      errorStyle: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "DMSans",
                        color: Colorstheam.red,
                        fontWeight: FontWeight.w100,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.clusterwhite,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),

                _buildAddressReadOnlyField(
                  screensize: screensize,
                  label: "State / Province",
                  hintText: "State / Province",
                  textController: controller.stateController,
                ),

                SizedBox(height: screensize.height * 0.01),

                _buildAddressReadOnlyField(
                  screensize: screensize,
                  label: "ZIP / PIN Code",
                  hintText: "ZIP / PIN Code",
                  textController: controller.zipController,
                ),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Text(
                      "Phone",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.015),
                Obx(
                  () => Padding(
                    padding: EdgeInsets.only(
                      left: screensize.width * 0.04,
                      right: screensize.width * 0.04,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          height: 50.h,
                          padding: EdgeInsets.symmetric(horizontal: 14.w),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colorstheam.clusterwhite),
                          ),
                          child: Center(
                            child: Text(
                              controller.selectedDialCode,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: "DMSans",
                                fontWeight: FontWeight.w400,
                                color: Colorstheam.nobelblack,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: TextFormField(
                            controller: controller.phoneController,
                            keyboardType: TextInputType.phone,
                            cursorColor: Colorstheam.nobelblack,
                            cursorErrorColor: Colorstheam.red,
                            selectionControls: Textselect(),
                            validator: controller.validatePhone,
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              hintText: "Phone Number",
                              hintStyle: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: "DMSans",
                                fontWeight: FontWeight.w400,
                                color: Colorstheam.lightgrey,
                              ),
                              errorStyle: TextStyle(
                                fontSize: 13.sp,
                                fontFamily: "DMSans",
                                color: Colorstheam.red,
                                fontWeight: FontWeight.w100,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 13.h,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.zero,
                                borderSide: BorderSide(
                                  color: Colorstheam.clusterwhite,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.zero,
                                borderSide: BorderSide(
                                  color: Colorstheam.clusterwhite,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.zero,
                                borderSide: BorderSide(
                                  color: Colorstheam.clusterwhite,
                                  width: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),
                Obx(
                      () => AnimatedButton(
                    onTap: () async {
                      if (controller.isSaving.value) {
                        debugPrint(
                          '[EDIT ADDRESS QA] Duplicate save tap blocked.',
                        );
                        return;
                      }

                      HapticFeedback.lightImpact();

                      FocusScope.of(context).unfocus();

                      debugPrint(
                        '[EDIT ADDRESS QA] Update button tapped.',
                      );

                      final success = await controller.saveAddress();

                      if (!success) {
                        debugPrint(
                          '[EDIT ADDRESS QA] Address update failed.',
                        );
                        return;
                      }

                      debugPrint(
                        '[EDIT ADDRESS QA] Address updated successfully.',
                      );

                      controller.resetForm();

                      if (Get.isRegistered<Addresslistcontroller>()) {
                        debugPrint(
                          '[EDIT ADDRESS QA] Refreshing address list.',
                        );

                        await Get.find<Addresslistcontroller>()
                            .loadAddresses();
                      }

                      final bottomNav =
                      Get.find<Bottomnavigationcontroller>();

                      bottomNav.selectedIndex.value = 4;

                      bottomNav.currentPage.value =
                          PageType.addresslist;

                      debugPrint(
                        '[EDIT ADDRESS QA] Navigated to address list.',
                      );
                    },

                    child: Padding(
                      padding: EdgeInsets.only(
                        left: screensize.width * 0.04,
                        right: screensize.width * 0.04,
                        bottom: screensize.height * 0.02,
                      ),

                      child: Container(
                        height: 40.h,
                        color: Colorstheam.nobelblack,

                        child: Center(
                          child: controller.isSaving.value
                              ? Row(
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                height: 15.h,
                                width: 15.w,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Colorstheam.white,
                                ),
                              ),

                              SizedBox(width: 10.w),

                              Text(
                                "Updating...",
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontFamily: "DMSans",
                                  fontWeight: FontWeight.w600,
                                  color: Colorstheam.white,
                                ),
                              ),
                            ],
                          )
                              : Text(
                            "Update Address",
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontFamily: "DMSans",
                              fontWeight: FontWeight.w600,
                              color: Colorstheam.white,
                            ),
                          ),
                        ),
                      ),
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
  Widget _buildAddressReadOnlyField({
    required Size screensize,
    required String label,
    required String hintText,
    required TextEditingController textController,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: screensize.width * 0.04,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: "DMSans",
              fontWeight: FontWeight.w600,
              color: Colorstheam.nobelblack,
            ),
          ),

          SizedBox(
            height: screensize.height * 0.015,
          ),

          TextFormField(
            controller: textController,
            readOnly: true,
            showCursor: false,
            enableInteractiveSelection: false,

            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return "Please select a valid address";
              }

              return null;
            },

            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: "DMSans",
              fontWeight: FontWeight.w400,
              color: Colorstheam.nobelblack,
            ),

            decoration: InputDecoration(
              hintText: hintText,

              hintStyle: TextStyle(
                fontSize: 14.sp,
                fontFamily: "DMSans",
                fontWeight: FontWeight.w400,
                color: Colorstheam.lightgrey,
              ),

              errorStyle: TextStyle(
                fontSize: 13.sp,
                fontFamily: "DMSans",
                color: Colorstheam.red,
                fontWeight: FontWeight.w100,
              ),

              contentPadding: EdgeInsets.symmetric(
                horizontal: 14.w,
                vertical: 13.h,
              ),

              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: Colorstheam.clusterwhite,
                ),
              ),

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: Colorstheam.clusterwhite,
                ),
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: Colorstheam.clusterwhite,
                  width: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        final Bottomnavigationcontroller bottomNav =
            Get.find<Bottomnavigationcontroller>();
        bottomNav.selectedIndex.value = 4;
        bottomNav.currentPage.value = PageType.addresslist;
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
