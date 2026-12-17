import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:maliaextention/apps/model/product_review_model.dart';
import 'package:maliaextention/apps/module/CollectionScreen/premium_customer_reviews_section.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/utils/malia_product_loader.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/apps/module/CollectionScreen/productdetails/controller/productdetailscontroller.dart';

class Productdetailsview extends GetView<Productdetailscontroller> {
  const Productdetailsview({super.key});
  void _selectOptionValue(String optionName, String value) {
    final currentVariant = controller.selectedVariant.value;
    final currentOptions = <String, String>{};
    final selectedOptions = currentVariant?['selectedOptions'] as List? ?? [];
    for (final option in selectedOptions) {
      if (option is Map) {
        final name = option['name']?.toString() ?? '';
        final optionValue = option['value']?.toString() ?? '';
        if (name.isNotEmpty && optionValue.isNotEmpty) {
          currentOptions[name] = optionValue;
        }
      }
    }
    currentOptions[optionName] = value;
    Map<String, dynamic>? matchingVariant;
    for (final variant in controller.variants) {
      final options = variant['selectedOptions'] as List? ?? [];
      var matches = true;
      for (final entry in currentOptions.entries) {
        final found = options.any(
          (option) =>
              option is Map &&
              option['name']?.toString() == entry.key &&
              option['value']?.toString() == entry.value,
        );
        if (!found) {
          matches = false;
          break;
        }
      }
      if (matches) {
        matchingVariant = variant;
        if (variant['availableForSale'] == true) {
          break;
        }
      }
    }
    if (matchingVariant != null) {
      controller.selectVariant(matchingVariant);
    }
  }

  void _showWishlistPicker() {
    final wishlistController = controller.wishlistController;
    if (controller.currentProductId.isEmpty) {
      AppSnackbar.error('Please wait until the product has loaded.');
      return;
    }
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 28.h),
        decoration: BoxDecoration(color: Colorstheam.white),
        child: SafeArea(
          top: false,
          child: Obx(() {
            final lists = wishlistController.wishlists.toList();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    color: Colorstheam.grey,
                  ),
                ),
                SizedBox(height: 22.h),
                Text(
                  'Save to wishlist',
                  style: TextStyle(
                    fontSize: 23.sp,
                    fontFamily: 'Urbanist',
                    fontWeight: FontWeight.bold,
                    color: Colorstheam.nobelblack,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  'Choose a collection for this product.',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: 'DMSans',
                    color: Colorstheam.grey,
                  ),
                ),
                SizedBox(height: 18.h),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: lists.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: Colorstheam.clusterwhite),
                    itemBuilder: (context, index) {
                      final wishlist = lists[index];
                      final id = wishlist['id'].toString();
                      final name = wishlist['name']?.toString() ?? 'Wishlist';
                      final products = wishlist['products'];
                      final count = products is List ? products.length : 0;
                      final alreadyAdded = wishlistController
                          .isProductInWishlist(id, controller.currentProductId);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          name,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontFamily: 'DMSans',
                            fontWeight: FontWeight.w600,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                        subtitle: Text(
                          '$count ${count == 1 ? 'item' : 'items'}',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontFamily: 'DMSans',
                            color: Colorstheam.grey,
                          ),
                        ),
                        trailing: Icon(
                          alreadyAdded
                              ? Icons.check_circle
                              : Icons.add_circle_outline,
                          color: Colorstheam.nobelblack,
                        ),
                        onTap: () {
                          if (alreadyAdded) {
                            Get.back();
                            AppSnackbar.error(
                              'This product is already in "$name".',
                            );
                            return;
                          }
                          controller.addCurrentProductToWishlist(id);
                          Get.back();
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          }),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width >= 600;
    final horizontalPadding = isTablet ? 32.0 : 16.0;
    final contentMaxWidth = isTablet ? 760.0 : double.infinity;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colorstheam.white,
        appBar: _buildAppBar(context, screenSize),
        body: Obx(() {
          if (controller.isLoadingProduct.value) {
            return const MaliaProductLoader();
          }
          if (controller.productError.value.isNotEmpty) {
            return _buildErrorView();
          }
          if (controller.productDetails.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 40.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 68.w,
                      width: 68.w,
                      decoration: BoxDecoration(
                        color: Colorstheam.clusterwhite.withOpacity(0.55),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 29.sp,
                        color: Colorstheam.nobelblack.withOpacity(0.7),
                      ),
                    ),

                    SizedBox(height: 22.h),

                    Text(
                      'Product Details Unavailable',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontFamily: 'Urbanist',
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: Colorstheam.nobelblack,
                      ),
                    ),

                    SizedBox(height: 9.h),

                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 270.w),
                      child: Text(
                        'We couldn’t find the details for this product right now. Please try again later.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontFamily: 'DMSans',
                          fontWeight: FontWeight.w400,
                          height: 1.6,
                          color: Colorstheam.grey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            color: Colorstheam.clusterwhite,
            backgroundColor: Colorstheam.nobelblack,
            onRefresh: controller.fetchProductDetails,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: controller.isLoggedIn == true ? 100.h : 24.h,
              ),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: contentMaxWidth),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildProductGallery(screenSize),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              SizedBox(height: 30.h),
                              _buildProductHeading(screenSize),
                              if (controller.isLoggedIn == true) ...[
                                SizedBox(height: 14.h),
                                _buildPriceAndAvailability(screenSize),
                                SizedBox(height: 28.h),
                                _buildEditorialDivider(),
                                SizedBox(height: 25.h),
                                _buildVariantOptions(screenSize),
                                _buildQuantityAndAddToCart(screenSize),
                                _buildBuyNow(screenSize),
                              ] else ...[
                                SizedBox(height: 20.h),
                                _buildProAccountSection(screenSize),
                              ],
                              SizedBox(height: 30.h),
                              _buildEditorialDivider(),
                              _buildProductDetails(screenSize),
                              _buildShippingInfo(screenSize),
                              _buildWarrantyInfo(screenSize),
                              _buildRecommendedProducts(screenSize),
                              Obx(() {
                                if (controller.isLoadingReviews.value) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }
                                if (controller.customerReviews.isEmpty) {
                                  return Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 25.h,
                                    ),
                                    child: Center(
                                      child: Text(
                                        controller.reviewsError.value.isNotEmpty
                                            ? controller.reviewsError.value
                                            : 'No reviews available yet.',
                                        style: TextStyle(
                                          fontFamily: 'DMSans',
                                          fontSize: 13.sp,
                                          color: Colorstheam.grey,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return PremiumCustomerReviewsSection(
                                  controller: controller,
                                );
                              }),
                              SizedBox(height: 35.h),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildEditorialDivider() {
    return Container(
      width: double.infinity,
      height: 1,
      color: Colorstheam.clusterwhite,
    );
  }
  Widget _buildQuantityAndAddToCart(Size screenSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // QUANTITY LABEL
        Text(
          'QUANTITY',
          style: TextStyle(
            fontFamily: 'DMSans',
            fontSize: 11.sp,
            letterSpacing: 1,
            fontWeight: FontWeight.w700,
            color: Colorstheam.dimgrey,
          ),
        ),

        SizedBox(height: 12.h),

        // QUANTITY SELECTOR
        Obx(() {
          return Row(
            children: [
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  controller.decreaseQty();
                },
                child: Container(
                  width: 42.w,
                  height: 42.w,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                  child: Icon(
                    Icons.remove,
                    size: 18.sp,
                    color: controller.quantity.value > 1
                        ? Colorstheam.nobelblack
                        : Colorstheam.grey,
                  ),
                ),
              ),

              Container(
                width: 58.w,
                height: 42.w,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Colorstheam.nobelblack),
                    bottom: BorderSide(color: Colorstheam.nobelblack),
                  ),
                ),
                child: Text(
                  controller.quantity.value.toString(),
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ),

              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  controller.increaseQty();
                },
                child: Container(
                  width: 42.w,
                  height: 42.w,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                  child: Icon(
                    Icons.add,
                    size: 18.sp,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ),
            ],
          );
        }),

        SizedBox(height: 20.h),

        // ADD TO CART BUTTON
        Obx(() {
          final available = controller.isAvailable;

          return AnimatedButton(
            onTap: () {
              if (!available) {
                AppSnackbar.error(
                  'This product is currently unavailable.',
                );
                return;
              }

              HapticFeedback.lightImpact();

              debugPrint('========== PRODUCT ADD TO CART ==========');
              debugPrint('Product: ${controller.productName}');
              debugPrint('Product ID: ${controller.currentProductId}');
              debugPrint('Variant: ${controller.selectedVariant.value?['id']}');
              debugPrint('Quantity: ${controller.quantity.value}');
              debugPrint('Price: ${controller.price}');
              debugPrint('Currency: ${controller.currencyCode}');
              debugPrint('Selected options: ${controller.selectedOptions}');
              debugPrint('==========================================');

              controller.addCurrentProductToCart();
            },
            child: Container(
              width: double.infinity,
              height: 50.h,
              decoration: BoxDecoration(
                color: available
                    ? Colorstheam.nobelblack
                    : Colorstheam.grey,
                border: Border.all(
                  color: available
                      ? Colorstheam.nobelblack
                      : Colorstheam.grey,
                ),
              ),
              child: Center(
                child: Text(
                  available ? 'ADD TO CART' : 'OUT OF STOCK',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: Colorstheam.white,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
  PreferredSizeWidget _buildAppBar(BuildContext context, Size screenSize) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: Colorstheam.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 58.h,
      titleSpacing: 0,
      leadingWidth: 56.w,
      leading: Padding(
        padding: EdgeInsets.only(left: 8.w),
        child: Center(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              final bottomNav = Get.find<Bottomnavigationcontroller>();
              bottomNav.selectedIndex.value = 1;
              bottomNav.currentPage.value = PageType.collectionlist;
            },
            child: Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: Colorstheam.nobelblack,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SvgPicture.asset(
                  'asset/svg/arrowleft.svg',
                  width: 11.w,
                  height: 11.w,
                  colorFilter: ColorFilter.mode(
                    Colorstheam.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      actions: [
        _headerIcon(
          icon: 'asset/svg/search.svg',
          onTap: () {
            HapticFeedback.lightImpact();
            final bottomNav = Get.find<Bottomnavigationcontroller>();
            bottomNav.selectedIndex.value = 0;
            bottomNav.currentPage.value = PageType.search;
          },
        ),
        SizedBox(width: 22.w),
        Padding(
          padding: EdgeInsets.only(right: 18.w),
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
                    'asset/svg/cart.svg',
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
                            fontSize: 11.sp,
                            fontFamily: 'Urbanist',
                            color: Colorstheam.white,
                            fontWeight: FontWeight.w700,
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
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(1.h),
        child: Container(height: 1.h, color: Colorstheam.clusterwhite),
      ),
    );
  }

  Widget _buildProductGallery(Size screenSize) {
    final isTablet = screenSize.width >= 600;
    final galleryHeight = isTablet ? 540.0 : 410.h;
    return SizedBox(
      height: galleryHeight,
      width: double.infinity,
      child: Stack(
        children: <Widget>[
          Obx(() {
            final images = controller.productImages.toList();
            if (images.isEmpty) {
              return Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  size: 40.w,
                  color: Colorstheam.grey,
                ),
              );
            }
            return CarouselSlider.builder(
              carouselController: controller.carouselController,
              itemCount: images.length,
              itemBuilder: (context, index, realIndex) {
                return SizedBox(
                  width: double.infinity,
                  child: Image.network(
                    images[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 40.w,
                        color: Colorstheam.grey,
                      ),
                    ),
                  ),
                );
              },
              options: CarouselOptions(
                height: galleryHeight,
                viewportFraction: 1,
                autoPlay: images.length > 1,
                autoPlayInterval: const Duration(seconds: 4),
                autoPlayAnimationDuration: const Duration(milliseconds: 700),
                onPageChanged: (index, reason) {
                  controller.currentIndex.value = index;
                },
              ),
            );
          }),
          Positioned(
            top: 18.h,
            left: 18.w,
            child: Obx(() {
              final total = controller.productImages.length;
              final current = controller.currentIndex.value + 1;
              if (total <= 1) return const SizedBox.shrink();
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
                color: Colorstheam.white,
                child: Text(
                  '$current / $total',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontFamily: 'DMSans',
                    fontWeight: FontWeight.w600,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              );
            }),
          ),
          Positioned(
            top: 16.h,
            right: 16.w,
            child: Obx(() {
              final selected = controller.isWishlisted.value;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  _showWishlistPicker();
                },
                child: Container(
                  width: 42.w,
                  height: 42.w,
                  decoration: BoxDecoration(
                    color: Colorstheam.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      selected
                          ? 'asset/svg/heart_filled.svg'
                          : 'asset/svg/heart.svg',
                      width: 20.w,
                      height: 20.w,
                      colorFilter: ColorFilter.mode(
                        Colorstheam.nobelblack,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          Positioned(
            bottom: 18.h,
            left: 16.w,
            right: 16.w,
            child: Obx(() {
              final images = controller.productImages.toList();
              final selectedIndex = controller.currentIndex.value;
              if (images.length <= 1) {
                return const SizedBox.shrink();
              }
              return SizedBox(
                height: 58.h,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, _) => SizedBox(width: 8.w),
                  itemBuilder: (context, index) {
                    final selected = selectedIndex == index;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        controller.carouselController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeInOut,
                        );
                        controller.currentIndex.value = index;
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 58.w,
                        height: 58.w,
                        padding: EdgeInsets.all(2.w),
                        decoration: BoxDecoration(
                          color: Colorstheam.white,
                          border: Border.all(
                            color: selected
                                ? Colorstheam.nobelblack
                                : Colorstheam.white,
                            width: selected ? 1.5 : 0,
                          ),
                        ),
                        child: Image.network(
                          images[index],
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildProductHeading(Size screenSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          controller.productName,
          style: TextStyle(
            height: 1.2,
            fontFamily: 'Urbanist',
            fontWeight: FontWeight.w700,
            color: Colorstheam.nobelblack,
            fontSize: screenSize.width >= 600 ? 32 : 26.sp,
          ),
        ),
        SizedBox(height: 9.h),
        Obx(() {
          if (controller.productReviewCount.value == 0) {
            return const SizedBox.shrink();
          }
          return Row(
            children: <Widget>[
              SvgPicture.asset('asset/svg/star.svg', width: 13.w, height: 13.w),
              SizedBox(width: 5.w),
              Text(
                controller.formattedRating,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.w600,
                  color: Colorstheam.nobelblack,
                ),
              ),
              SizedBox(width: 5.w),
              Text(
                '(${controller.productReviewCount.value} reviews)',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: 'DMSans',
                  color: Colorstheam.grey,
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  String _formattedPrice() {
    final amount = double.tryParse(controller.price);
    if (amount == null) {
      return '${controller.currencyCode} ${controller.price}';
    }
    if (controller.currencyCode == 'USD') {
      return '\$${amount.toStringAsFixed(2)}';
    }
    return '${controller.currencyCode} ${amount.toStringAsFixed(2)}';
  }

  Widget _buildPriceAndAvailability(Size screenSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '45 Minutes',
          style: TextStyle(
            fontSize: 13.sp,
            fontFamily: 'DMSans',
            fontWeight: FontWeight.w600,
            color: Colorstheam.burntearth,
          ),
        ),
        SizedBox(height: 8.h),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _formattedPrice(),
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w800,
                  color: Colorstheam.nobelblack,
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              color: Colorstheam.nobelblack,
              child: Text(
                'PRO PRICING',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: Colorstheam.white,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: <Widget>[
            Container(
              width: 9.w,
              height: 9.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: controller.isAvailable
                    ? Colorstheam.green
                    : Colorstheam.grey,
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              controller.isAvailable
                  ? 'Available in stock'
                  : 'Currently unavailable',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: controller.isAvailable
                    ? Colorstheam.green
                    : Colorstheam.grey,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVariantOptions(Size screenSize) {
    return Obx(() {
      final definitions = controller.optionDefinitions.where((definition) {
        final name = definition['name']?.toString().trim().toLowerCase() ?? '';
        final values = definition['values'] as List? ?? [];
        if (name == 'title' &&
            values.length == 1 &&
            values.first.toString().trim().toLowerCase() == 'default title') {
          return false;
        }
        return values.isNotEmpty;
      }).toList();
      final selectedVariant = controller.selectedVariant.value;
      final selectedOptions =
          selectedVariant?['selectedOptions'] as List? ?? [];
      if (definitions.isEmpty) {
        return const SizedBox.shrink();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: definitions.map((definition) {
          final name = definition['name']?.toString() ?? '';
          final values = definition['values'] as List? ?? [];
          var selectedValue = '';
          for (final option in selectedOptions) {
            if (option is Map && option['name']?.toString() == name) {
              selectedValue = option['value']?.toString() ?? '';
              break;
            }
          }
          return Padding(
            padding: EdgeInsets.only(bottom: 23.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      name.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 11.sp,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                        color: Colorstheam.dimgrey,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        selectedValue,
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: Colorstheam.nobelblack,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 13.h),
                if (name.toLowerCase().contains('shade'))
                  _buildShadeOptions(name, values, selectedValue)
                else
                  _buildStandardOptions(name, values, selectedValue),
              ],
            ),
          );
        }).toList(),
      );
    });
  }


  Widget _buildShadeOptions(String name, List values, String selectedValue) {
    return Obx(() {
      final currentValue = controller.selectedOptionValue(name);

      return Wrap(
        spacing: 12.w,
        runSpacing: 16.h,
        children: values.map((rawValue) {
          final value = rawValue.toString();
          final selected = value == currentValue;

          // Get the actual shade image from Shopify.
          final imageUrl = controller.getShadeImage(value);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.lightImpact();
              _selectOptionValue(name, value);
            },
            child: SizedBox(
              width: 76.w,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 66.w,
                    height: 66.w,
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected
                            ? Colorstheam.nobelblack
                            : Colorstheam.clusterwhite,
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: imageUrl != null
                        ? Image.network(
                      imageUrl,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return Container(
                          color: Colorstheam.clusterwhite,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 20.sp,
                            color: Colorstheam.grey,
                          ),
                        );
                      },
                    )
                        : Container(
                      color: Colorstheam.clusterwhite,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.palette_outlined,
                        size: 20.sp,
                        color: Colorstheam.grey,
                      ),
                    ),
                  ),
                  SizedBox(height: 7.h),
                  Text(
                    value,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 10.sp,
                      fontWeight: selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: selected
                          ? Colorstheam.nobelblack
                          : Colorstheam.dimgrey,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    });
  }


  Widget _buildStandardOptions(String name, List values, String selectedValue) {
    return Wrap(
      spacing: 9.w,
      runSpacing: 9.h,
      children: values.map((rawValue) {
        final value = rawValue.toString();
        final selected = selectedValue == value;
        return GestureDetector(
          onTap: () => _selectOptionValue(name, value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 17.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: selected ? Colorstheam.nobelblack : Colorstheam.white,
              border: Border.all(color: Colorstheam.nobelblack, width: 1),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: selected ? Colorstheam.white : Colorstheam.nobelblack,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBuyNow(Size screenSize) {
    return Padding(
      padding: EdgeInsets.only(top: 11.h),
      child: AnimatedButton(
        onTap: () {},
        child: Container(
          height: 48.h,
          decoration: BoxDecoration(
            color: Colorstheam.white,
            border: Border.all(color: Colorstheam.nobelblack),
          ),
          child: Center(
            child: Text(
              'BUY NOW',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: Colorstheam.nobelblack,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProAccountSection(Size screenSize) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      color: Colorstheam.clusterwhite,
      child: Column(
        children: <Widget>[
          Text(
            'PRO ACCOUNT REQUIRED',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 21.sp,
              fontWeight: FontWeight.bold,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            'Maliá products are available exclusively to licensed hair stylists. Create your free pro account to access professional pricing, Malia education and to place orders.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 13.sp,
              height: 1.7,
              fontWeight: FontWeight.w500,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 20.h),
          _proButton('PRO STYLIST REGISTRATION'),
          SizedBox(height: 10.h),
          _proButton('SIGN IN'),
          SizedBox(height: 18.h),
          Text(
            'Locate Certified Maliá Stylists Near You',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 4.h),
          Container(width: 180.w, height: 1.h, color: Colorstheam.nobelblack),
        ],
      ),
    );
  }

  Widget _proButton(String title) {
    return AnimatedButton(
      onTap: () {
        HapticFeedback.lightImpact();

        if (title.toUpperCase().contains('REGISTRATION')) {
          Get.toNamed(Routes.PROSTYLISTREGISTRATION);
        } else if (title.toUpperCase().contains('SIGN IN')) {
          Get.toNamed(Routes.LOGIN);
        }
      },
      child: Container(
        width: double.infinity,
        height: 44.h,
        color: Colorstheam.nobelblack,
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 13.sp,
              fontWeight: FontWeight.bold,
              color: Colorstheam.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductDetails(Size screenSize) {
    return _buildInfoTile(
      title: 'Product Details',
      subtitle: 'PRODUCT INFORMATION',
      child: Obx(() {
        final description = controller.description;
        if (description.trim().isEmpty) {
          return const SizedBox.shrink();
        }
        return Text(
          controller.formatProductDescription(description),
          style: TextStyle(
            fontFamily: 'DMSans',
            fontSize: 14.sp,
            height: 1.8,
            fontWeight: FontWeight.w400,
            color: Colorstheam.dimgrey,
          ),
        );
      }),
    );
  }

  Widget _buildShippingInfo(Size screenSize) {
    return _buildInfoTile(
      title: 'Shipping Information',
      subtitle: 'DELIVERY & SHIPPING',
      child: Obx(() {
        final description = controller.shippingDescription.value;
        if (description.trim().isEmpty) {
          return Text(
            'Shipping information is currently unavailable.',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 14.sp,
              color: Colorstheam.dimgrey,
            ),
          );
        }
        return HtmlWidget(
          description,
          textStyle: TextStyle(
            fontFamily: 'DMSans',
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
            color: Colorstheam.dimgrey,
            height: 1.7,
          ),
        );
      }),
    );
  }

  Widget _buildWarrantyInfo(Size screenSize) {
    return _buildInfoTile(
      title: 'Warranty Information',
      subtitle: 'QUALITY PROMISE',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _infoText(
            'At Malia Extensions, each piece of hair is inspected before it leaves our warehouse.',
          ),
          SizedBox(height: 12.h),
          _infoText(
            'Satisfaction Guaranteed:',
            bold: true,
            color: Colorstheam.nobelblack,
          ),
          _infoText(
            'If your product does not meet our quality promise, please notify us within 7 days of delivery.',
          ),
          SizedBox(height: 12.h),
          _infoText('Exclusions:', bold: true, color: Colorstheam.nobelblack),
          _infoText(
            'The warranty does not cover custom coloring, lightening or perming, improper installation, or incorrect at-home care.',
          ),
          SizedBox(height: 12.h),
          _infoText(
            'Follow Malia’s aftercare guidelines and use professional, stylist-approved installation and maintenance methods.',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 2.h),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colorstheam.clusterwhite, width: 1),
        ),
      ),
      child: Theme(
        data: Theme.of(Get.context!).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: EdgeInsets.symmetric(vertical: 10.h),
          childrenPadding: EdgeInsets.only(bottom: 20.h),
          shape: const Border(),
          collapsedShape: const Border(),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                  color: Colorstheam.dimgrey,
                ),
              ),
              SizedBox(height: 7.h),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: Colorstheam.nobelblack,
                ),
              ),
            ],
          ),
          trailing: Icon(Icons.add, size: 23.sp, color: Colorstheam.nobelblack),
          children: <Widget>[
            Align(alignment: Alignment.centerLeft, child: child),
          ],
        ),
      ),
    );
  }

  Widget _infoText(String text, {bool bold = false, Color? color}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'DMSans',
          fontSize: 14.sp,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color: color ?? Colorstheam.dimgrey,
          height: 1.6,
        ),
      ),
    );
  }

  Widget _buildRecommendedProducts(Size screenSize) {
    return Obx(() {
      if (controller.isLoadingRecommendations.value) {
        return Padding(
          padding: EdgeInsets.all(20.h),
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      if (controller.recommendedProducts.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: EdgeInsets.only(top: 28.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'You May Also Like',
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 23.sp,
                fontWeight: FontWeight.bold,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              height: 250.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.recommendedProducts.length,
                separatorBuilder: (_, _) => SizedBox(width: 14.w),
                itemBuilder: (context, index) {
                  final item = controller.recommendedProducts[index];

                  final imageUrl =
                      item['featuredImage']?['url']?.toString() ?? '';
                  final title = item['title']?.toString() ?? '';
                  final amount =
                      item['priceRange']?['minVariantPrice']?['amount']
                          ?.toString() ??
                      '0.00';
                  final currency =
                      item['priceRange']?['minVariantPrice']?['currencyCode']
                          ?.toString() ??
                      'USD';

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final productData = <String, String>{
                        'id': item['id']?.toString() ?? '',
                        'name': title,
                        'title': title,
                        'handle': item['handle']?.toString() ?? '',
                        'image': imageUrl,
                        'price': amount,
                      };
                      HapticFeedback.lightImpact();
                      final bottomNav = Get.find<Bottomnavigationcontroller>();
                      bottomNav.selectedIndex.value = 1;
                      bottomNav.openProductDetails(productData);
                    },
                    child: SizedBox(
                      width: 165.w,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 165.w,
                            height: 165.w,
                            child: imageUrl.isEmpty
                                ? Container(
                                    color: Colorstheam.clusterwhite,
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: Colorstheam.grey,
                                    ),
                                  )
                                : Image.network(
                                    imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink(),
                                  ),
                          ),
                          SizedBox(height: 9.h),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: Colorstheam.nobelblack,
                            ),
                          ),
                          SizedBox(height: 5.h),
                          Text(
                            '$currency $amount',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: Colorstheam.nobelblack,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              controller.productError.value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 14.sp,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 18.h),
            GestureDetector(
              onTap: controller.fetchProductDetails,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 26.w, vertical: 13.h),
                color: Colorstheam.nobelblack,
                child: Text(
                  'RETRY',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerIcon({required String icon, VoidCallback? onTap}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 24.w,
        height: 24.w,
        child: SvgPicture.asset(icon, width: 22.w, height: 22.w),
      ),
    );
  }
}
