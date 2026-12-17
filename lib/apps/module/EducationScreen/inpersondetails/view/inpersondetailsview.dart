
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/EducationScreen/inpersondetails/controller/inpersondetailscontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/utils/malia_product_loader.dart';

class Inpersondetailsview extends GetView<Inpersondetailscontroller> {
  const Inpersondetailsview({super.key});

  Color get black => Colorstheam.nobelblack;
  Color get white => Colorstheam.white;
  Color get beige => const Color(0xFFF3F0E9);
  Color get muted => const Color(0xFF77746F);
  Color get line => const Color(0xFFE8E5DF);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: white,
      appBar: _buildAppBar(),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: MaliaProductLoader());
        }

        if (controller.errorMessage.value.isNotEmpty ||
            controller.product.isEmpty) {
          return _errorState();
        }

        return _productContent();
      }),
      bottomNavigationBar: Obx(() {
        if (controller.isLoading.value ||
            controller.product.isEmpty ||
            controller.errorMessage.value.isNotEmpty) {
          return const SizedBox.shrink();
        }

        return _bottomPurchaseBar();
      }),
    );
  }

  // --------------------------------------------------
  // APP BAR
  // --------------------------------------------------


  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      leadingWidth: 58.w,
      leading: Padding(
        padding: EdgeInsets.only(left: 16.w),
        child: _backButton(),
      ),
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(1.h),
        child: Container(
          height: 1.h,
          color: Colorstheam.clusterwhite,
        ),
      ),
    );
  }

  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        final nav = Get.find<Bottomnavigationcontroller>();
        nav.selectedIndex.value = 3;
        nav.currentPage.value = PageType.inperson;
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
  // --------------------------------------------------
  // MAIN CONTENT
  // --------------------------------------------------

  Widget _productContent() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(bottom: 30.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _gallery(),
          _productHeading(),
          _eventOverview(),
          _venueSection(),
          _aboutSection(),
          _includedSection(),
          _requiredSection(),
          if (controller.variants.length > 1) _variantSection(),
          SizedBox(height: 30.h),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // IMAGE GALLERY
  // --------------------------------------------------

  Widget _gallery() {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1.05,
          child: Obx(() {
            final imageUrl = controller.selectedImageUrl;

            if (imageUrl.isEmpty) {
              return _imagePlaceholder();
            }

            return Image.network(
              imageUrl,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _imagePlaceholder(),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return Container(
                  color: beige,
                  alignment: Alignment.center,
                  child: SizedBox(
                    height: 23.h,
                    width: 23.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.4,
                      color: black,
                    ),
                  ),
                );
              },
            );
          }),
        ),
        Obx(() {
          if (controller.images.length <= 1) {
            return const SizedBox.shrink();
          }

          return SizedBox(
            height: 91.h,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(
                horizontal: 20.w,
                vertical: 12.h,
              ),
              scrollDirection: Axis.horizontal,
              itemCount: controller.images.length,
              separatorBuilder: (_, __) => SizedBox(width: 10.w),
              itemBuilder: (context, index) {
                final image =
                    controller.images[index]['url']?.toString() ?? '';

                final selected =
                    controller.selectedImageIndex.value == index;

                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.selectImage(index);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 66.w,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected ? black : line,
                        width: selected ? 1.5 : 0.8,
                      ),
                    ),
                    child: image.isEmpty
                        ? _imagePlaceholder()
                        : Image.network(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _imagePlaceholder(),
                    ),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: beige,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 34.sp,
        color: muted,
      ),
    );
  }

  // --------------------------------------------------
  // PRODUCT HEADING
  // --------------------------------------------------

  Widget _productHeading() {
    return Padding(
      padding: EdgeInsets.fromLTRB(22.w, 25.h, 22.w, 27.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 1.h,
                width: 25.w,
                color: black,
              ),
              SizedBox(width: 9.w),
              Text(
                'MALIÁ EDUCATION',
                style: TextStyle(
                  fontSize: 9.sp,
                  letterSpacing: 2,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
            ],
          ),
          SizedBox(height: 15.h),
          Text(
            controller.productTitle,
            style: TextStyle(
              fontSize: 29.sp,
              height: 1.17,
              letterSpacing: -0.8,
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.w700,
              color: black,
            ),
          ),
          SizedBox(height: 17.h),
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 11.w,
                  vertical: 8.h,
                ),
                color: beige,
                child: Text(
                  'IN-PERSON EDUCATION',
                  style: TextStyle(
                    fontSize: 8.sp,
                    letterSpacing: 1,
                    fontFamily: 'DMSans',
                    fontWeight: FontWeight.w700,
                    color: black,
                  ),
                ),
              ),
              const Spacer(),
              _price(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _price() {
    return Obx(() {
      final amount = controller.price;
      if (amount.isEmpty) return const SizedBox.shrink();

      return Text(
        '${controller.currencyCode} $amount',
        style: TextStyle(
          fontSize: 17.sp,
          fontFamily: 'DMSans',
          fontWeight: FontWeight.w700,
          color: black,
        ),
      );
    });
  }

  // --------------------------------------------------
  // EVENT OVERVIEW
  // --------------------------------------------------

  Widget _eventOverview() {
    return Obx(() {
      if (!controller.hasEventDate && !controller.hasEventTime) {
        return const SizedBox.shrink();
      }

      return Container(
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 16.w),
        padding: EdgeInsets.fromLTRB(19.w, 20.h, 19.w, 21.h),
        decoration: BoxDecoration(
          color: beige,
          border: Border.all(color: const Color(0xFFE9E5DC)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'YOUR CLASS EXPERIENCE',
              style: TextStyle(
                fontSize: 9.sp,
                letterSpacing: 1.6,
                fontFamily: 'DMSans',
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
            SizedBox(height: 19.h),
            if (controller.hasEventDate)
              _overviewItem(
                icon: Icons.calendar_today_outlined,
                label: 'CLASS DATE',
                value: controller.eventDate.value,
              ),
            if (controller.hasEventDate && controller.hasEventTime)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 16.h),
                child: Container(height: 1.h, color: line),
              ),
            if (controller.hasEventTime)
              _overviewItem(
                icon: Icons.access_time_rounded,
                label: 'CLASS TIME',
                value: controller.eventTime.value,
              ),
          ],
        ),
      );
    });
  }

  Widget _overviewItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          height: 42.w,
          width: 42.w,
          decoration: BoxDecoration(
            color: white.withOpacity(0.8),
          ),
          child: Icon(icon, color: black, size: 19.sp),
        ),
        SizedBox(width: 14.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 8.sp,
                  letterSpacing: 1.2,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
              SizedBox(height: 5.h),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14.sp,
                  height: 1.3,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.w700,
                  color: black,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // VENUE
  // --------------------------------------------------

  Widget _venueSection() {
    return Obx(() {
      if (!controller.hasVenue) {
        return const SizedBox.shrink();
      }

      return _sectionContainer(
        title: 'THE LOCATION',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 22.sp,
                  color: black,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (controller.venueName.value.isNotEmpty)
                        Text(
                          controller.venueName.value,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontFamily: 'Urbanist',
                            fontWeight: FontWeight.w700,
                            color: black,
                          ),
                        ),
                      if (controller.venueAddress.value.isNotEmpty) ...[
                        SizedBox(height: 7.h),
                        Text(
                          controller.venueAddress.value,
                          style: TextStyle(
                            fontSize: 12.sp,
                            height: 1.6,
                            fontFamily: 'DMSans',
                            color: muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 19.h),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                controller.openMap();
              },
              child: Container(
                height: 48.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: black,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.directions_outlined,
                      size: 18.sp,
                      color: white,
                    ),
                    SizedBox(width: 9.w),
                    Text(
                      'OPEN IN MAPS',
                      style: TextStyle(
                        fontSize: 9.sp,
                        letterSpacing: 1.3,
                        fontFamily: 'DMSans',
                        fontWeight: FontWeight.w700,
                        color: white,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Icon(
                      Icons.arrow_outward,
                      size: 13.sp,
                      color: white,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // --------------------------------------------------
  // ABOUT CLASS
  // --------------------------------------------------

  Widget _aboutSection() {
    return Obx(() {
      if (!controller.hasAboutClass) {
        return const SizedBox.shrink();
      }

      return _sectionContainer(
        title: 'ABOUT THE CLASS',
        child: Text(
          controller.aboutClass.value,
          style: TextStyle(
            fontSize: 13.sp,
            height: 1.85,
            fontFamily: 'DMSans',
            color: muted,
          ),
        ),
      );
    });
  }

  // --------------------------------------------------
  // INCLUDED
  // --------------------------------------------------

  Widget _includedSection() {
    return Obx(() {
      if (!controller.hasIncludedItems) {
        return const SizedBox.shrink();
      }

      return _sectionContainer(
        title: 'WHAT’S INCLUDED',
        child: Column(
          children: controller.includedItems
              .map((item) => _bulletItem(item))
              .toList(),
        ),
      );
    });
  }

  // --------------------------------------------------
  // REQUIRED ITEMS
  // --------------------------------------------------

  Widget _requiredSection() {
    return Obx(() {
      if (!controller.hasRequiredItems) {
        return const SizedBox.shrink();
      }

      return _sectionContainer(
        title: 'WHAT YOU NEED TO BRING',
        child: Column(
          children: controller.requiredItems
              .map((item) => _bulletItem(item))
              .toList(),
        ),
      );
    });
  }

  // --------------------------------------------------
  // TICKET VARIANTS
  // --------------------------------------------------

  Widget _variantSection() {
    return _sectionContainer(
      title: 'SELECT YOUR TICKET',
      child: Obx(() {
        return Column(
          children: List.generate(controller.variants.length, (index) {
            final variant = controller.variants[index];
            final title = variant['title']?.toString() ?? '';
            final available = variant['availableForSale'] == true;
            final selected =
                controller.selectedVariantIndex.value == index;

            final variantPrice = variant['price'];
            final amount = variantPrice is Map
                ? variantPrice['amount']?.toString() ?? ''
                : '';

            return GestureDetector(
              onTap: available
                  ? () {
                HapticFeedback.selectionClick();
                controller.selectVariant(index);
              }
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: double.infinity,
                margin: EdgeInsets.only(bottom: 10.h),
                padding: EdgeInsets.all(15.w),
                decoration: BoxDecoration(
                  color: selected ? beige : white,
                  border: Border.all(
                    color: selected ? black : line,
                    width: selected ? 1.2 : 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 19.sp,
                      color: available ? black : muted,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.isEmpty ? 'Standard ticket' : title,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontFamily: 'DMSans',
                              fontWeight: FontWeight.w600,
                              color: available ? black : muted,
                            ),
                          ),
                          if (!available) ...[
                            SizedBox(height: 5.h),
                            Text(
                              'SOLD OUT',
                              style: TextStyle(
                                fontSize: 8.sp,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w700,
                                color: muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (amount.isNotEmpty)
                      Text(
                        '${controller.currencyCode} $amount',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: 'DMSans',
                          fontWeight: FontWeight.w700,
                          color: available ? black : muted,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  // --------------------------------------------------
  // REUSABLE SECTION
  // --------------------------------------------------

  Widget _sectionContainer({
    required String title,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 1.h,
          margin: EdgeInsets.symmetric(horizontal: 22.w),
          color: line,
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(22.w, 25.h, 22.w, 25.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.sp,
                        letterSpacing: 1.5,
                        fontFamily: 'DMSans',
                        fontWeight: FontWeight.bold,
                        color: black,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 19.h),
              child,
            ],
          ),
        ),
      ],
    );
  }

  Widget _bulletItem(String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 13.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 6.w,
            width: 6.w,
            margin: EdgeInsets.only(top: 7.h, right: 12.w),
            decoration: BoxDecoration(
              color: black,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.sp,
                height: 1.6,
                fontFamily: 'DMSans',
                color: muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // BOTTOM GRAB YOUR SEAT BAR
  // --------------------------------------------------

  Widget _bottomPurchaseBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 13.h, 20.w, 14.h),
      decoration: BoxDecoration(
        color: white,
        border: Border(
          top: BorderSide(color: line, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Obx(() {
          final available = controller.canAddToCart;
          final loading = controller.isAddingToCart.value;

          return Row(
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CLASS PRICE',
                      style: TextStyle(
                        fontSize: 8.sp,
                        letterSpacing: 1.2,
                        fontFamily: 'DMSans',
                        fontWeight: FontWeight.w700,
                        color: muted,
                      ),
                    ),
                    SizedBox(height: 5.h),
                    Text(
                      controller.price.isEmpty
                          ? '--'
                          : '${controller.currencyCode} ${controller.price}',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: 'DMSans',
                        fontWeight: FontWeight.w700,
                        color: black,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 13.w),
              Expanded(
                flex: 6,
                child: GestureDetector(
                  onTap: !available || loading
                      ? null
                      : () {
                    HapticFeedback.lightImpact();
                    controller.addToCart();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 52.h,
                    alignment: Alignment.center,
                    color: available ? black : Colors.grey.shade400,
                    child: loading
                        ? SizedBox(
                      height: 19.h,
                      width: 19.w,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: white,
                      ),
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          available
                              ? 'GRAB YOUR SEAT'
                              : 'UNAVAILABLE',
                          style: TextStyle(
                            fontSize: 10.sp,
                            letterSpacing: 1.1,
                            fontFamily: 'DMSans',
                            fontWeight: FontWeight.w700,
                            color: white,
                          ),
                        ),
                        if (available) ...[
                          SizedBox(width: 8.w),
                          Icon(
                            Icons.arrow_forward,
                            color: white,
                            size: 15.sp,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // --------------------------------------------------
  // ERROR STATE
  // --------------------------------------------------

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(25.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 42.sp,
              color: muted,
            ),
            SizedBox(height: 16.h),
            Text(
              controller.errorMessage.value.isNotEmpty
                  ? controller.errorMessage.value
                  : 'Class details are not available.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                height: 1.5,
                fontFamily: 'DMSans',
                color: black,
              ),
            ),
            SizedBox(height: 21.h),
            GestureDetector(
              onTap: controller.retryLoadProduct,
              child: Container(
                height: 46.h,
                width: 155.w,
                color: black,
                alignment: Alignment.center,
                child: Text(
                  'TRY AGAIN',
                  style: TextStyle(
                    fontSize: 10.sp,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'DMSans',
                    color: white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
