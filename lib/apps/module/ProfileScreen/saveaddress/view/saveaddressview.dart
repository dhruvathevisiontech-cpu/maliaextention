// ignore_for_file: prefer_const_constructors_in_immutables
import 'package:get/get.dart';
import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/apps/module/ProfileScreen/addresslist/controller/addresslistcontroller.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/animation/textselect.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/saveaddress/controller/saveaddresscontroller.dart';

class Saveaddressview extends GetView<Saveaddresscontroller> {
  const Saveaddressview({super.key});
  void _showCountryPicker() {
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
                  Apptext.addnewaddress,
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
                                      controller.selectedCountry.value.isEmpty
                                      ? Colorstheam.grey
                                      : Colorstheam.nobelblack,
                                ),
                              ),
                            ),
                            SvgPicture.asset(
                              "asset/svg/arrowdown.svg",
                              colorFilter: ColorFilter.mode(
                                Colorstheam.nobelblack,
                                BlendMode.srcIn,
                              ),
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
                        return "Please select or enter your address";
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
                  if (controller.isSearching.value) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      child: Center(
                        child: SizedBox(
                          height: 18.w,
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
                            FocusScope.of(context).unfocus();
                            await controller.selectAddress(address);
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 12.h,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                                    children: [
                                      Text(
                                        address['address'] ?? '',
                                        style: TextStyle(
                                          fontSize: 14.sp,
                                          fontFamily: 'DMSans',
                                          fontWeight: FontWeight.w600,
                                          color: Colorstheam.nobelblack,
                                        ),
                                      ),
                                      SizedBox(height: 3.h),
                                      Text(
                                        address['location'] ?? '',
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          fontFamily: 'DMSans',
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
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: screensize.width * 0.04,
                    ),
                    child: Text(
                      "State/Province",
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
                  child: TextFormField(
                    controller: controller.stateController,
                    readOnly: true,
                    showCursor: false,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    cursorColor: Colorstheam.nobelblack,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Please enter your state/province";
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: "State/Province",
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screensize.height * 0.01),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: screensize.width * 0.04,
                    ),
                    child: Text(
                      "ZIP/Postal code",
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
                  child: TextFormField(
                    controller: controller.zipController,
                    readOnly: true,
                    showCursor: false,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    cursorColor: Colorstheam.nobelblack,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return "Please enter your ZIP/Postal code";
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: "ZIP/Postal code",
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 13.h,
                      ),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colorstheam.clusterwhite),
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
                            textInputAction: TextInputAction.done,
                            cursorColor: Colorstheam.nobelblack,
                            cursorErrorColor: Colorstheam.red,
                            selectionControls: Textselect(),
                            validator: controller.validatePhone,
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
                Obx(() {
                  final isSaving = controller.isSaving.value;

                  return AnimatedButton(
                    onTap: () async {
                      if (controller.isSaving.value) return;

                      HapticFeedback.lightImpact();
                      FocusScope.of(context).unfocus();

                      final bottomNav =
                      Get.find<Bottomnavigationcontroller>();

                      final source = bottomNav.saveAddressSource.value;

                      debugPrint(
                        '[ADDRESS QA] ========== SAVE BUTTON TAPPED ==========',
                      );

                      debugPrint(
                        '[ADDRESS QA] Navigation source: ${source.name}',
                      );

                      final success = await controller.saveAddress();

                      if (!success) {
                        debugPrint('[ADDRESS QA] Save address failed.');
                        return;
                      }

                      if (!context.mounted || controller.isClosed) return;

                      // Capture the Shopify address ID before resetting the form.
                      final savedAddressId =
                          controller.lastSavedAddressId.value;

                      debugPrint('[ADDRESS QA] Address saved successfully.');

                      debugPrint(
                        '[ADDRESS QA] Newly saved address ID available: '
                            '${savedAddressId.isNotEmpty}',
                      );

                      controller.resetForm();

                      // Refresh existing Profile address list if registered.
                      if (Get.isRegistered<Addresslistcontroller>()) {
                        debugPrint('[ADDRESS QA] Refreshing address list.');

                        await Get.find<Addresslistcontroller>()
                            .loadAddresses();
                      }

                      if (!context.mounted || controller.isClosed) return;

                      if (bottomNav.currentPage.value != PageType.saveaddress ||
                          bottomNav.selectedIndex.value != 4 ||
                          bottomNav.saveAddressSource.value != source) {
                        debugPrint(
                          '[ADDRESS QA] Return navigation skipped: Screen changed.',
                        );
                        return;
                      }

                      // Return to the correct screen.
                      bottomNav.returnFromSaveAddress(
                        savedAddressId: savedAddressId,
                      );

                      debugPrint(
                        '[ADDRESS QA] Save address return navigation completed.',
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
                        alignment: Alignment.center,
                        child: isSaving
                            ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16.w,
                              height: 16.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: Colorstheam.white,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Text(
                              'Saving...',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontFamily: 'DMSans',
                                fontWeight: FontWeight.w600,
                                color: Colorstheam.white,
                              ),
                            ),
                          ],
                        )
                            : Text(
                          'Save',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontFamily: 'DMSans',
                            fontWeight: FontWeight.w600,
                            color: Colorstheam.clusterwhite,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (controller.isSaving.value) {
          debugPrint(
            '[ADDRESS QA] Back navigation blocked: '
                'Address save in progress.',
          );
          return;
        }

        HapticFeedback.lightImpact();

        final bottomNav =
        Get.find<Bottomnavigationcontroller>();

        debugPrint(
          '[ADDRESS QA] ========== BACK BUTTON TAPPED ==========',
        );

        debugPrint(
          '[ADDRESS QA] Navigation source: '
              '${bottomNav.saveAddressSource.value.name}',
        );

        controller.resetForm();

        // No address ID because the customer cancelled.
        bottomNav.returnFromSaveAddress();

        debugPrint(
          '[ADDRESS QA] Back navigation completed.',
        );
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
