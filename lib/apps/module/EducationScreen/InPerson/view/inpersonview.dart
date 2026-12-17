import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/InPerson/controller/inpersoncontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/utils/malia_product_loader.dart';
import 'package:maliaextention/apps/module/EducationScreen/inpersondetails/controller/inpersondetailscontroller.dart';


class Inpersonview extends GetView<Inpersoncontroller> {
  const Inpersonview({super.key});
  Color get black => Colorstheam.nobelblack;
  Color get white => Colorstheam.white;
  Color get beige => const Color(0xFFF2F0EB);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: white,
      appBar: _buildAppBar(),
      body: Obx(() {
        if (controller.isLoadingEducation.value) {
          return Center(
            child: MaliaProductLoader(),
          );
        }
        if (controller.classes.isEmpty) {
          return _emptyState();
        }
        final classes = controller.classes.toList();
        return RefreshIndicator(
          color: Colorstheam.clusterwhite,
          backgroundColor: Colorstheam.nobelblack,
          onRefresh: controller.loadEducation,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _catalogueHeader(classes.length),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    return _classItem(
                      classes[index],
                      index,
                    );
                  },
                  childCount: classes.length,
                ),
              ),
              SliverToBoxAdapter(
                child: _hostClassSection(),
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: 35.h),
              ),
            ],
          ),
        );
      }),
    );
  }
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: white,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      title: Padding(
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
      actions: [
        _headerIcon(
          icon: 'asset/svg/search.svg',
          onTap: () {
            HapticFeedback.lightImpact();
            final nav = Get.find<Bottomnavigationcontroller>();
            nav.selectedIndex.value = 0;
            nav.currentPage.value = PageType.search;
          },
        ),
        SizedBox(width: 22.w),
        Padding(
          padding: EdgeInsets.only(right: 20.w),
          child: _cartIcon(),
        ),
      ],
    );
  }
  Widget _cartIcon() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        final nav = Get.find<Bottomnavigationcontroller>();
        nav.selectedIndex.value = 0;
        nav.currentPage.value = PageType.viewcart;
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SvgPicture.asset(
            'asset/svg/cart.svg',
            height: 22.h,
            width: 22.w,
          ),
          if (Get.isRegistered<Cartcontroller>())
            Obx(() {
              final quantity = Get.find<Cartcontroller>().totalQuantity;
              if (quantity <= 0) {
                return const SizedBox.shrink();
              }
              return Positioned(
                right: -8.w,
                top: -8.h,
                child: Container(
                  constraints: BoxConstraints(
                    minWidth: 17.w,
                    minHeight: 17.h,
                  ),
                  alignment: Alignment.center,
                  padding: EdgeInsets.all(3.w),
                  decoration: BoxDecoration(
                    color: black,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    quantity > 99 ? '99+' : '$quantity',
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: white,
                    ),
                  ),
                ),
              );
            }),
        ],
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
        nav.currentPage.value = PageType.education;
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
  Widget _headerIcon({required String icon, required VoidCallback onTap,}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 24.w,
        height: 24.w,
        child: SvgPicture.asset(
          icon,
          height: 22.h,
          width: 22.w,
        ),
      ),
    );
  }
  Widget _catalogueHeader(int count) {
    final title = controller.collectionTitle.value.isNotEmpty ? controller.collectionTitle.value : 'In-Person Education';
    final description = controller.collectionDescription.value;
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 30.h, 20.w, 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THE MALIA EDUCATION EXPERIENCE',
            style: TextStyle(
              fontSize: 9.sp,
              letterSpacing: 1.8,
              fontFamily: 'DMSans',
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade600,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            title,
            style: TextStyle(
              fontSize: 34.sp,
              height: 1.08,
              letterSpacing: -0.5,
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.w600,
              color: black,
            ),
          ),
          if (description.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Text(
              description,
              style: TextStyle(
                fontSize: 13.sp,
                height: 1.6,
                fontFamily: 'DMSans',
                color: Colors.grey.shade700,
              ),
            ),
          ],
          SizedBox(height: 25.h),
          Row(
            children: [
              Text(
                'AVAILABLE CLASSES',
                style: TextStyle(
                  fontSize: 10.sp,
                  letterSpacing: 1.4,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.w700,
                  color: black,
                ),
              ),
              const Spacer(),
              Text(
                '$count ${count == 1 ? 'CLASS' : 'CLASSES'}',
                style: TextStyle(
                  fontSize: 10.sp,
                  letterSpacing: 1,
                  fontFamily: 'DMSans',
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          SizedBox(height: 13.h),
          Container(
            height: 1.h,
            color: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }
  Widget _classItem(Map<String, dynamic> item, int index,) {
    final title = item['title']?.toString() ?? '';
    final description = item['description']?.toString() ?? '';
    return Column(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openClass(item),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 18.w,
              vertical: 17.h,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 112.w,
                  height: 130.h,
                  child: _productImage(item),
                ),
                SizedBox(width: 15.w),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 2.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CLASS ${(index + 1).toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: 9.sp,
                            letterSpacing: 1.5,
                            fontFamily: 'DMSans',
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        SizedBox(height: 9.h),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18.sp,
                            height: 1.17,
                            fontFamily: 'Urbanist',
                            fontWeight: FontWeight.w600,
                            color: black,
                          ),
                        ),
                        if (description.isNotEmpty) ...[
                          SizedBox(height: 7.h),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.sp,
                              height: 1.4,
                              fontFamily: 'DMSans',
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                        SizedBox(height: 9.h),
                        _price(item),
                        SizedBox(height: 12.h),
                        _viewDetailsButton(),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 5.w),
                Padding(
                  padding: EdgeInsets.only(top: 52.h),
                  child: Icon(
                    Icons.arrow_forward_ios,
                    size: 12.sp,
                    color: black,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 18.w),
          child: Container(
            height: 1.h,
            color: Colors.grey.shade200,
          ),
        ),
      ],
    );
  }
  Widget _productImage(Map<String, dynamic> item) {
    final imageUrl = item['imageUrl']?.toString() ?? '';
    if (imageUrl.isEmpty) {
      return Container(
        color: beige,
        alignment: Alignment.center,
        child: Icon(
          Icons.image_outlined,
          size: 28.sp,
          color: Colors.grey.shade500,
        ),
      );
    }
    return Image.network(
      imageUrl,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) {
          return child;
        }
        return Container(
          color: beige,
          alignment: Alignment.center,
          child: SizedBox(
            height: 20.h,
            width: 20.w,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: black,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: beige,
          alignment: Alignment.center,
          child: Icon(
            Icons.image_not_supported_outlined,
            size: 26.sp,
            color: Colors.grey.shade500,
          ),
        );
      },
    );
  }
  Widget _price(Map<String, dynamic> item) {
    final price = item['price']?.toString() ?? '';
    final currency = item['currencyCode']?.toString() ?? 'USD';
    if (price.isEmpty) {
      return const SizedBox.shrink();
    }
    return Text(
      '$currency $price',
      style: TextStyle(
        fontSize: 11.sp,
        fontFamily: 'DMSans',
        fontWeight: FontWeight.w700,
        color: black,
      ),
    );
  }
  Widget _viewDetailsButton() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'VIEW CLASS DETAILS',
          style: TextStyle(
            fontSize: 10.sp,
            letterSpacing: 0.8,
            fontFamily: 'DMSans',
            fontWeight: FontWeight.bold,
            color: black,
          ),
        ),
        SizedBox(width: 6.w),
        Icon(
          Icons.arrow_forward,
          size: 12.sp,
          color: black,
        ),
      ],
    );
  }
  Widget _hostClassSection() {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(18.w, 32.h, 18.w, 0),
      padding: EdgeInsets.fromLTRB(22.w, 25.h, 22.w, 25.h),
      color: beige,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FOR EDUCATORS',
            style: TextStyle(
              fontSize: 9.sp,
              letterSpacing: 1.8,
              fontFamily: 'DMSans',
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade600,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            'Share your expertise.',
            style: TextStyle(
              fontSize: 27.sp,
              height: 1.12,
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.w600,
              color: black,
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            'Bring your knowledge and experience to the Malia education community.',
            style: TextStyle(
              fontSize: 12.sp,
              height: 1.55,
              fontFamily: 'DMSans',
              color: Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 20.h),
          GestureDetector(

            onTap: () {
              HapticFeedback.lightImpact();

              final user = FirebaseAuth.instance.currentUser;
              final isLoggedIn = user != null && !user.isAnonymous;

              if (!isLoggedIn) {
                debugPrint('[HOST CLASS NAV] Guest user. Redirecting to onboarding.');

                Get.offAllNamed('/onboarding');
                return;
              }

              debugPrint('[HOST CLASS NAV] Logged-in user. Opening Host A Class.');

              final nav = Get.find<Bottomnavigationcontroller>();

              nav.changeIndex(4);
              nav.currentPage.value = PageType.hostclass;

              debugPrint('[HOST CLASS NAV] Selected tab: ${nav.selectedIndex.value}');
              debugPrint('[HOST CLASS NAV] Current page: ${nav.currentPage.value}');
            },

            child: Container(
              height: 47.h,
              width: double.infinity,
              color: black,
              alignment: Alignment.center,
              child: Text(
                'HOST A CLASS',
                style: TextStyle(
                  fontSize: 10.sp,
                  letterSpacing: 1.3,
                  fontFamily: 'DMSans',
                  fontWeight: FontWeight.w700,
                  color: white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(25.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 38.sp,
              color: Colors.grey.shade500,
            ),
            SizedBox(height: 15.h),
            Text(
              controller.educationError.value.isNotEmpty ? controller.educationError.value : 'No in-person classes found.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                height: 1.5,
                fontFamily: 'DMSans',
                color: black,
              ),
            ),
            SizedBox(height: 20.h),
            GestureDetector(
              onTap: controller.loadEducation,
              child: Container(
                height: 45.h,
                width: 150.w,
                color: black,
                alignment: Alignment.center,
                child: Text(
                  'TRY AGAIN',
                  style: TextStyle(
                    fontSize: 10.sp,
                    letterSpacing: 1,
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
  Future<void> _openClass(Map<String, dynamic> item) async {
    HapticFeedback.lightImpact();

    final handle = item['handle']?.toString() ?? '';

    if (handle.isEmpty) {
      debugPrint('[INPERSON NAV] ERROR: Product handle is missing.');
      return;
    }

    debugPrint('[INPERSON NAV] Opening class: $handle');

    final detailsController =
    Get.isRegistered<Inpersondetailscontroller>()
        ? Get.find<Inpersondetailscontroller>()
        : Get.put(Inpersondetailscontroller());

    final nav = Get.find<Bottomnavigationcontroller>();

    nav.selectedIndex.value = 3;
    nav.currentPage.value = PageType.inpersondetails;

    await detailsController.loadProduct(handle);
  }
}