import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/CollectionScreen/premium_customer_reviews_section.dart';
import 'package:maliaextention/apps/module/CollectionScreen/productdetails/controller/productdetailscontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';
class AllProductReviewsView extends StatelessWidget {
  final Productdetailscontroller controller;
  const AllProductReviewsView({super.key, required this.controller,});
  @override
  Widget build(BuildContext context) {
    Size screensize = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.white,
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
          padding: EdgeInsets.only(left: screensize.width * 0.04,),
          child: Row(
            children: <Widget>[
              _backButton(),
              SizedBox(width: 12.w),
              Text(
                "Customer Review",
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
      ),
      body: Obx(() {
        if (controller.isLoadingReviews.value) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.black,),
          );
        }
        if (controller.customerReviews.isEmpty) {
          return const Center(
            child: Text('No customer reviews available.'),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 12,
          ),
          child: PremiumCustomerReviewsSection(
            controller: controller,
            showAllReviews: true,
          ),
        );
      }),
    );
  }
  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Get.back();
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
}