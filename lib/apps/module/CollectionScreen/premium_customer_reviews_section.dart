
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:maliaextention/apps/model/product_review_model.dart';
import 'package:maliaextention/apps/module/CollectionScreen/all_product_reviews_view.dart';
import 'package:maliaextention/apps/module/CollectionScreen/productdetails/controller/productdetailscontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';

class PremiumCustomerReviewsSection extends StatelessWidget {
  final Productdetailscontroller controller;
  final bool showAllReviews;

  const PremiumCustomerReviewsSection({
    super.key,
    required this.controller,
    this.showAllReviews = false,
  });

  static const Color _gold = Color(0xFFC29A60);
  static const Color _ink = Color(0xFF191919);
  static const Color _muted = Color(0xFF89847E);
  static const Color _ivory = Color(0xFFFAF8F4);
  static const Color _border = Color(0xFFECE8E1);
  static const Color _green = Color(0xFF52765A);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final rating = controller.productRating.value;
      final count = controller.productReviewCount.value;

      return Container(
        width: double.infinity,
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeading(),
            SizedBox(height: 20.h),

            _buildRatingOverview(rating, count),

            SizedBox(height: 25.h),

            Row(
              children: [
                Text(
                  'CUSTOMER EXPERIENCES',
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: _muted,
                  ),
                ),
                const Spacer(),
                Text(
                  '$count ${count == 1 ? 'REVIEW' : 'REVIEWS'}',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 10.sp,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),
              ],
            ),

            SizedBox(height: 13.h),

            if (controller.isLoadingReviews.value)
              _buildLoading()
            else if (controller.customerReviews.isNotEmpty)
              Column(
                children: [
                  _buildReviewList(),
                  _buildViewAllButton(),
                ],
              )
            else
              _buildEmptyState(),
          ],
        ),
      );
    });
  }

  // --------------------------------------------------
  // SECTION HEADING
  // --------------------------------------------------

  Widget _buildHeading() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THE MALIÁ EXPERIENCE',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  color: _gold,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Customer Reviews',
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 25.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: _ink,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 11.w,
            vertical: 8.h,
          ),
          decoration: BoxDecoration(
            color: _ivory,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(5.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.star_rounded,
                color: _gold,
                size: 16.sp,
              ),
              SizedBox(width: 4.w),
              Text(
                controller.productRating.value.toStringAsFixed(1),
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // RATING OVERVIEW
  // --------------------------------------------------

  Widget _buildRatingOverview(double rating, int count) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 18.w,
        vertical: 19.h,
      ),
      decoration: BoxDecoration(
        color: _ivory,
        borderRadius: BorderRadius.circular(7.r),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                rating.toStringAsFixed(1),
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 43.sp,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                  color: _ink,
                ),
              ),
              SizedBox(height: 9.h),
              _buildStars(rating, size: 17.sp),
            ],
          ),

          Container(
            height: 57.h,
            width: 1,
            margin: EdgeInsets.symmetric(horizontal: 20.w),
            color: _border,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: _gold, size: 14.sp),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        'A LITTLE LOVE FROM OUR CUSTOMERS',
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 8.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: _gold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Text(
                  'Your trust means everything.',
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: _ink,
                  ),
                ),
                SizedBox(height: 7.h),
                Text(
                  '$count customer experiences and counting.',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 10.sp,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // STAR RATING
  // --------------------------------------------------

  Widget _buildStars(double rating, {double? size}) {
    final safeRating = rating.clamp(0.0, 5.0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final value = index + 1;

        IconData icon;

        if (safeRating >= value) {
          icon = Icons.star_rounded;
        } else if (safeRating >= value - 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }

        return Padding(
          padding: EdgeInsets.only(right: 2.w),
          child: Icon(
            icon,
            color: _gold,
            size: size ?? 15.sp,
          ),
        );
      }),
    );
  }

  // --------------------------------------------------
  // REVIEW LIST
  // --------------------------------------------------

  Widget _buildReviewList() {
    final reviews = showAllReviews
        ? controller.customerReviews.toList()
        : controller.customerReviews.take(2).toList();

    return Column(
      children: [
        for (int i = 0; i < reviews.length; i++) ...[
          _buildReviewCard(reviews[i]),

          if (i != reviews.length - 1)
            const SizedBox(height: 18),
        ],
      ],
    );
  }
  Widget _buildViewAllButton() {
    return Obx(() {
      final totalReviews = controller.productReviewCount.value;

      if (showAllReviews || totalReviews <= 2) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 12),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              Get.to(
                    () => AllProductReviewsView(
                  controller: controller,
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.black,
              side: const BorderSide(color: Colors.black),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            child: Text(
              'VIEW ALL $totalReviews REVIEWS',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      );
    });
  }
  // --------------------------------------------------
  // INDIVIDUAL REVIEW CARD
  // --------------------------------------------------

  Widget _buildReviewCard(ProductReviewModel review) {
    final name = review.reviewerName.trim().isEmpty
        ? 'Customer'
        : review.reviewerName.trim();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7.r),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer details
          Row(
            children: [
              _buildAvatar(review, name),
              SizedBox(width: 11.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Urbanist',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      review.date,
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 10.sp,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),

              if (review.verifiedBuyer)
                _buildVerifiedBadge(),
            ],
          ),

          SizedBox(height: 15.h),

          // Rating
          _buildStars(review.rating, size: 15.sp),

          // Review title
          if (review.title.trim().isNotEmpty) ...[
            SizedBox(height: 10.h),
            Text(
              review.title.trim(),
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 16.sp,
                fontWeight: FontWeight.w800,
                height: 1.3,
                color: _ink,
              ),
            ),
          ],

          // Review body
          if (review.body.trim().isNotEmpty) ...[
            SizedBox(height: 7.h),
            Text(
              review.body.trim(),
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 12.5.sp,
                height: 1.7,
                color: const Color(0xFF5F5B56),
              ),
            ),
          ],

          // Review images
          if (review.reviewImages.isNotEmpty) ...[
            SizedBox(height: 15.h),
            _buildReviewPhotos(review.reviewImages),
          ],
        ],
      ),
    );
  }

  // --------------------------------------------------
  // CUSTOMER AVATAR
  // --------------------------------------------------

  Widget _buildAvatar(ProductReviewModel review, String name) {
    final image = review.profileImage.trim();

    if (image.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          image,
          width: 43.w,
          height: 43.w,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildInitials(name, review),
        ),
      );
    }

    return _buildInitials(name, review);
  }

  Widget _buildInitials(String name, ProductReviewModel review) {
    final initials = review.reviewerInitials.trim().isNotEmpty
        ? review.reviewerInitials.trim()
        : _getInitials(name);

    return Container(
      width: 43.w,
      height: 43.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF0EAE1),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFE5D9C9),
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontFamily: 'Urbanist',
          fontSize: 13.sp,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF51483F),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'C';
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // --------------------------------------------------
  // VERIFIED BADGE
  // --------------------------------------------------

  Widget _buildVerifiedBadge() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 7.w,
        vertical: 5.h,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5F0),
        borderRadius: BorderRadius.circular(3.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_rounded,
            color: _green,
            size: 12.sp,
          ),
          SizedBox(width: 4.w),
          Text(
            'Verified',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 9.sp,
              fontWeight: FontWeight.w700,
              color: _green,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // REVIEW PHOTOS
  // --------------------------------------------------

  Widget _buildReviewPhotos(List<String> images) {
    return SizedBox(
      height: 88.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, __) => SizedBox(width: 9.w),
        itemBuilder: (context, index) {
          final image = images[index];

          return GestureDetector(
            onTap: () => _showReviewImage(context, image),
            child: Container(
              width: 88.w,
              height: 88.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5.r),
                border: Border.all(color: _border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5.r),
                child: Image.network(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) {
                    return Container(
                      color: _ivory,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: _muted,
                        size: 22.sp,
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // --------------------------------------------------
  // FULL SCREEN IMAGE
  // --------------------------------------------------

  void _showReviewImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.94),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.all(14.w),
          child: Stack(
            alignment: Alignment.topRight,
            children: [
              InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) {
                    return const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white,
                        size: 40,
                      ),
                    );
                  },
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --------------------------------------------------
  // LOADING STATE
  // --------------------------------------------------

  Widget _buildLoading() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 40.h),
      child: const Center(
        child: SizedBox(
          width: 23,
          height: 23,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: _gold,
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // EMPTY STATE
  // --------------------------------------------------

  Widget _buildEmptyState() {
    final error = controller.reviewsError.value;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 35.h),
      child: Column(
        children: [
          Icon(
            Icons.reviews_outlined,
            color: const Color(0xFFB9B0A5),
            size: 34.sp,
          ),
          SizedBox(height: 11.h),
          Text(
            error.isNotEmpty ? error : 'No reviews yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 15.sp,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            'Customer experiences will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 11.sp,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }
}