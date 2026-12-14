import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/CollectionScreen/collectionlist/controller/collectionlistcontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/utils/malia_product_loader.dart';

class Collectionlistview extends GetView<Collectionlistcontroller> {
  const Collectionlistview({super.key});
  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final bottomNav = Get.find<Bottomnavigationcontroller>();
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
            padding: EdgeInsets.only(left: screenSize.width * 0.04),
            child: Row(
              children: <Widget>[
                _backButton(),
                SizedBox(width: screenSize.width * 0.02),
                Expanded(
                  child: Obx(
                    () => Text(
                      bottomNav.selectedCollectionName.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontFamily: 'Urbanist',
                        fontWeight: FontWeight.bold,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            _headerIcon(
              icon: 'asset/svg/Filter.svg',
              onTap: () {
                HapticFeedback.lightImpact();
                bottomNav.selectedIndex.value = 1;
                bottomNav.currentPage.value = PageType.filter;
              },
            ),
            SizedBox(width: 20.w),
            _headerIcon(
              icon: 'asset/svg/search.svg',
              onTap: () {
                HapticFeedback.lightImpact();
                bottomNav.selectedIndex.value = 0;
                bottomNav.currentPage.value = PageType.search;
              },
            ),
            SizedBox(width: 20.w),
            Padding(
              padding: EdgeInsets.only(right: screenSize.width * 0.04),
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
                                fontSize: 11.sp,
                                fontFamily: "Urbanist",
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
        ),
        body: SafeArea(
          top: false,
          child: Obx(() {
            if (controller.isLoadingCollections.value) {
              return const MaliaProductLoader();
            }
            if (controller.metaobjectCollections.isEmpty) {
              return _emptyState(
                controller.errorMessage.value.isNotEmpty
                    ? controller.errorMessage.value
                    : 'No collections available.',
              );
            }
            final collectionName = bottomNav.selectedCollectionName.value;
            final matchingParent = controller.metaobjectCollections
                .firstWhereOrNull(
                  (item) =>
                      item['title'].toString().toLowerCase() ==
                      collectionName.toLowerCase(),
                );
            if (matchingParent == null) {
              return _emptyState(
                'No Shopify collection matches "$collectionName".',
              );
            }
            controller.loadSubCollectionsForParent(collectionName);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(height: 15.h),
                Expanded(child: _productsSection()),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _productsSection() {
    return Obx(() {
      if (controller.isLoadingProducts.value) {
        return const MaliaProductLoader();
      }
      final products = controller.products;
      if (products.isEmpty) {
        return _emptyState("No products found in this collection.");
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 24.w,
                      height: 1.h,
                      color: Colorstheam.nobelblack,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      'CURATED FOR YOU',
                      style: TextStyle(
                        fontSize: 9.sp,
                        letterSpacing: 2,
                        fontFamily: 'DMSans',
                        color: Colorstheam.dimgrey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Find Your Perfect Match',
                        style: TextStyle(
                          height: 1.15,
                          fontSize: 24.sp,
                          fontFamily: 'Urbanist',
                          fontWeight: FontWeight.w700,
                          color: Colorstheam.nobelblack,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colorstheam.clusterwhite,
                        border: Border.all(
                          color: Colorstheam.lightgrey,
                          width: 0.6,
                        ),
                      ),
                      child: Text(
                        '${products.length.toString().padLeft(2, '0')} ITEMS',
                        style: TextStyle(
                          fontSize: 9.sp,
                          letterSpacing: 0.8,
                          fontFamily: 'DMSans',
                          fontWeight: FontWeight.w700,
                          color: Colorstheam.nobelblack,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 7.h),
                Text(
                  'Explore our collection and discover your signature look.',
                  style: TextStyle(
                    height: 1.5,
                    fontSize: 11.sp,
                    fontFamily: 'DMSans',
                    color: Colorstheam.dimgrey,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.fromLTRB(15.w, 0, 15.w, 25.h),
              physics: const BouncingScrollPhysics(),
              itemCount: products.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 13.w,
                mainAxisSpacing: 23.h,
                mainAxisExtent: 320.h,
              ),
              itemBuilder: (context, index) {
                return _productCard(products[index], index);
              },
            ),
          ),
        ],
      );
    });
  }

  Widget _productCard(Map<String, String> product, int index) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        final bottomNav = Get.find<Bottomnavigationcontroller>();
        bottomNav.selectedIndex.value = 1;
        bottomNav.openProductDetails(product);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Stack(
            children: <Widget>[
              Container(
                height: 190.h,
                width: double.infinity,
                color: Colorstheam.clusterwhite,
                child: product['image'] != null && product['image']!.isNotEmpty
                    ? Image.network(
                        product['image']!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (context, error, stackTrace) {
                          return _imagePlaceholder();
                        },
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return _imagePlaceholder();
                        },
                      )
                    : _imagePlaceholder(),
              ),
              Positioned(
                top: 10.h,
                right: 10.w,
                child: Obx(() {
                  final isWishlisted = controller.isWishlisted(product);
                  return Material(
                    color: Colorstheam.white,
                    shape: const CircleBorder(),
                    elevation: 1,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        controller.toggleWishlist(product);
                      },
                      child: SizedBox(
                        width: 35.w,
                        height: 35.w,
                        child: Center(
                          child: SvgPicture.asset(
                            isWishlisted
                                ? 'asset/svg/heart_filled.svg'
                                : 'asset/svg/heart.svg',
                            width: 17.w,
                            height: 17.w,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
          SizedBox(height: 11.h),
          Text(
            product['name'] ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              height: 1.25,
              fontSize: 14.sp,
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.w700,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 7.h),
          Row(
            children: <Widget>[
              SvgPicture.asset(
                'asset/svg/star.svg',
                height: 12.w,
                width: 12.w,
                color: Colorstheam.dimgrey,
              ),
              SizedBox(width: 5.w),
              Text(
                (product['rating'] ?? '').isNotEmpty
                    ? product['rating']!
                    : 'New Arrival',
                style: TextStyle(
                  fontSize: 10.sp,
                  fontFamily: 'DMSans',
                  color: Colorstheam.dimgrey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(top: 10.h),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colorstheam.lightgrey, width: 0.7),
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'LOGIN TO SEE PRICE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.sp,
                      letterSpacing: 0.7,
                      fontFamily: 'DMSans',
                      fontWeight: FontWeight.w700,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16.sp,
                  color: Colorstheam.nobelblack,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colorstheam.clusterwhite,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.image_outlined, size: 28.sp, color: Colorstheam.grey),
            SizedBox(height: 6.h),
            Text(
              'IMAGE UNAVAILABLE',
              style: TextStyle(
                fontSize: 8.sp,
                letterSpacing: 1,
                fontFamily: 'DMSans',
                color: Colorstheam.dimgrey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 40.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                color: Colorstheam.clusterwhite.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_outlined,
                size: 27.sp,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 22.h),
            Text(
              'Nothing to show yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17.sp,
                fontFamily: 'Urbanist',
                fontWeight: FontWeight.w700,
                color: Colorstheam.nobelblack,
                letterSpacing: 0.2,
              ),
            ),
            SizedBox(height: 9.h),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 280.w),
              child: Text(
                message,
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

  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        final bottomNav = Get.find<Bottomnavigationcontroller>();
        bottomNav.selectedIndex.value = 1;
        bottomNav.currentPage.value = PageType.collection;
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
            'asset/svg/arrowleft.svg',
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
        child: SvgPicture.asset(icon, width: 22.w, height: 22.w),
      ),
    );
  }
}
