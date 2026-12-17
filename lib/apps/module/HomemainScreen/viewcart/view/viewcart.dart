import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/apps/module/HomemainScreen/checkoutwebview.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/animation/textselect.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/apps/module/HomemainScreen/viewcart/controller/viewcartcontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';

class Viewcart extends GetView<Viewcartcontroller> {
  const Viewcart({super.key});
  void _cartViewLog(String message) {
    debugPrint('🛒 [CART VIEW] $message');
  }
  @override
  Widget build(BuildContext context) {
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
          toolbarHeight: 58.h,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1.h),
            child: Container(height: 1.h, color: Colorstheam.clusterwhite),
          ),
          title: Padding(
            padding: EdgeInsets.only(left: 16.w),
            child: Row(
              children: <Widget>[
                _backButton(),
                SizedBox(width: 12.w),
                Text(
                  Apptext.viewcarttitle,
                  style: TextStyle(
                    fontSize: 21.sp,
                    fontFamily: "Urbanist",
                    fontWeight: FontWeight.w700,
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
            SizedBox(width: 20.w),
            Padding(
              padding: EdgeInsets.only(right: 16.w),
              child: _headerIcon(
                icon: "asset/svg/wishlist.svg",
                onTap: () {
                  HapticFeedback.lightImpact();
                  final bottomNav = Get.find<Bottomnavigationcontroller>();
                  bottomNav.selectedIndex.value = 2;
                  bottomNav.currentPage.value = PageType.wishlist;
                },
              ),
            ),
          ],
        ),
        body: Obx(() {
          final cartItems = controller.cartController.cartItems;

          _cartViewLog('Cart screen updated');
          _cartViewLog('Products displayed: ${cartItems.length}');
          _cartViewLog(
            'Total quantity: ${controller.cartController.totalQuantity}',
          );
          _cartViewLog(
            'Subtotal: ${controller.cartController.subtotal}',
          );
          _cartViewLog(
            'Total: ${controller.cartController.total}',
          );

          if (cartItems.isEmpty) {
            _cartViewLog('Cart is EMPTY');
            return _buildEmptyCartView(context);
          }

          for (int i = 0; i < cartItems.length; i++) {
            final item = cartItems[i];
            _cartViewLog(
              'Item $i: ${item["name"] ?? item["title"]}, '
                  'Quantity: ${item["quantity"]}, '
                  'Price: ${item["price"]}',
            );
          }
          if (cartItems.isEmpty) {
            return _buildEmptyCartView(context);
          }
          return _buildCartList(cartItems, context);
        }),
      ),
    );
  }
  Widget _buildEmptyCartView(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
      child: Column(
        children: <Widget>[
          Text(
            "Your Cart is empty!",
            style: TextStyle(
              fontSize: 18.sp,
              fontFamily: "DMSans",
              color: Colorstheam.black,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            "Add your favorite items to bag.",
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: "DMSans",
              fontWeight: FontWeight.w500,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 16.h),
          AnimatedButton(
            onTap: () {
              _cartViewLog('ADD MORE ITEMS tapped');
              HapticFeedback.lightImpact();
              final bottomNav = Get.find<Bottomnavigationcontroller>();
              bottomNav.selectedIndex.value = 1;
              bottomNav.currentPage.value = PageType.collection;
            },
            child: Container(
              height: 44.h,
              width: 171.w,
              color: Colorstheam.nobelblack,
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  "Shop Best Sellers",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: "DMSans",
                    fontWeight: FontWeight.bold,
                    color: Colorstheam.clusterwhite,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 36.h),
          Obx(() {
            final cartController = controller.cartController;
            final products = cartController.recommendedProducts;
            if (cartController.isLoadingRecommendations.value &&
                products.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (products.isEmpty) {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    "You May Also Like",
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontFamily: "Urbanist",
                      fontWeight: FontWeight.bold,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                _buildHorizontalProductList1(context),
              ],
            );
          }),
        ],
      ),
    );
  }
  Widget _buildCartList(List cartItems, BuildContext context) {
    Size screensize = MediaQuery.of(context).size;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(height: screensize.height * 0.02),
          _buildDeliveryAddressSection(context),
          SizedBox(height: 20.h),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cartItems.length,
            separatorBuilder: (_, _) => SizedBox(height: 16.h),
            itemBuilder: (context, index) {
              return _buildCartItemCard(cartItems[index], index, context);
            },
          ),
          SizedBox(height: 16.h),
          AnimatedButton(
            child: Padding(
              padding: EdgeInsets.only(left: screensize.width * 0.04, right: screensize.width * 0.04,),
              child: Container(
                height: 40.h,
                color: Colorstheam.nobelblack,
                child: Align(
                  alignment: Alignment.center,
                  child: Text(
                    "Add More Items",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.bold,
                      color: Colorstheam.clusterwhite,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Padding(
            padding: EdgeInsets.only(left: screensize.width * 0.04, right: screensize.width * 0.04,),
            child: Divider(color: Colorstheam.clusterwhite, height: 1),
          ),
          SizedBox(height: 12.h),
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(left: screensize.width * 0.04, right: screensize.width * 0.04,),
              child: Text(
                "Pair Well With",
                style: TextStyle(
                  fontSize: 20.sp,
                  fontFamily: "Urbanist",
                  fontWeight: FontWeight.bold,
                  color: Colorstheam.nobelblack,
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          _buildHorizontalProductList(context),
          Padding(
            padding: EdgeInsets.only(left: screensize.width * 0.04, right: screensize.width * 0.04,),
            child: Divider(height: 1, color: Colorstheam.clusterwhite),
          ),
          SizedBox(height: 16.h),
          _buildOrderNoteSection(context),
          SizedBox(height: 24.h),
          _buildDiscountCouponSection(context),
          SizedBox(height: 24.h),
          _buildPriceDetailsSection(context),
          SizedBox(height: 20.h),
          Obx(() {
            if (controller.cartController.cartItems.isEmpty) {
              return const SizedBox.shrink();
            }
            return _buildBottomCheckoutBar();
          }),
        ],
      ),
    );
  }
  Widget _buildOrderNoteSection(BuildContext context) {
    Size screensize = MediaQuery.of(context).size;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: screensize.width * 0.04),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            "Order Note",
            style: TextStyle(
              fontSize: 15.sp,
              fontFamily: "Urbanist",
              fontWeight: FontWeight.w700,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            "Add any special instructions for your order.",
            style: TextStyle(
              fontSize: 12.sp,
              fontFamily: "DMSans",
              fontWeight: FontWeight.w400,
              color: Colorstheam.dimgrey,
            ),
          ),
          SizedBox(height: 12.h),
          TextFormField(
            minLines: 3,
            maxLines: 5,
            keyboardType: TextInputType.multiline,
            cursorColor: Colorstheam.nobelblack,
            selectionControls: Textselect(),
            style: TextStyle(
              fontSize: 13.sp,
              fontFamily: "DMSans",
              fontWeight: FontWeight.w500,
              color: Colorstheam.nobelblack,
            ),
            decoration: InputDecoration(
              hintText: "Write your note here...",
              hintStyle: TextStyle(
                fontSize: 13.sp,
                fontFamily: "DMSans",
                fontWeight: FontWeight.w400,
                color: Colorstheam.lightgrey,
              ),
              filled: true,
              fillColor: Colorstheam.white,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14.w,
                vertical: 14.h,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: Colorstheam.clusterwhite,
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: Colorstheam.nobelblack,
                  width: 1.2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: Colorstheam.errorColor, width: 1),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(
                  color: Colorstheam.errorColor,
                  width: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildDiscountCouponSection(BuildContext context) {
    Size screensize = MediaQuery.of(context).size;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: screensize.width * 0.04),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            "Discount Coupon",
            style: TextStyle(
              fontSize: 15.sp,
              fontFamily: "Urbanist",
              fontWeight: FontWeight.w700,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            "Have a promo code? Apply it here.",
            style: TextStyle(
              fontSize: 12.sp,
              fontFamily: "DMSans",
              fontWeight: FontWeight.w400,
              color: Colorstheam.dimgrey,
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            children: <Widget>[
              Expanded(
                child: SizedBox(
                  height: 46.h,
                  child: TextFormField(
                    controller: controller.promoCodeController,
                    cursorColor: Colorstheam.nobelblack,
                    textCapitalization: TextCapitalization.characters,
                    selectionControls: Textselect(),
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w600,
                      color: Colorstheam.nobelblack,
                    ),
                    decoration: InputDecoration(
                      hintText: "Enter promo code",
                      hintStyle: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "DMSans",
                        fontWeight: FontWeight.w400,
                        color: Colorstheam.lightgrey,
                      ),
                      filled: true,
                      fillColor: Colorstheam.white,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 13.w,
                        vertical: 12.h,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.clusterwhite,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.nobelblack,
                          width: 1.2,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.errorColor,
                          width: 1,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(
                          color: Colorstheam.errorColor,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              AnimatedButton(
                onTap: controller.isApplyingPromoCode.value ? null : controller.applyPromoCode,
                child: controller.isApplyingPromoCode.value
                    ? Container(
                        height: 46.h,
                        width: 105.w,
                        color: Colorstheam.grey,
                        alignment: Alignment.center,
                        child: Text(
                          "Processing...",
                          style: TextStyle(
                            fontSize: 13.sp,
                            letterSpacing: 0.8,
                            fontFamily: "DMSans",
                            fontWeight: FontWeight.w700,
                            color: Colorstheam.clusterwhite,
                          ),
                        ),
                      )
                    : Container(
                        height: 46.h,
                        width: 105.w,
                        color: Colorstheam.nobelblack,
                        alignment: Alignment.center,
                        child: Text(
                          "APPLY",
                          style: TextStyle(
                            fontSize: 13.sp,
                            letterSpacing: 0.8,
                            fontFamily: "DMSans",
                            fontWeight: FontWeight.w700,
                            color: Colorstheam.clusterwhite,
                          ),
                        ),
                      ),
              ),
            ],
          ),
          Obx(() {
            if (controller.appliedPromoCode.value.isEmpty) {
              return const SizedBox.shrink();
            }
            return Container(
              margin: EdgeInsets.only(top: 10.h),
              padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 10.h),
              color: Colorstheam.nobelblack,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SvgPicture.asset(
                    "asset/svg/offer.svg",
                    height: 15.h,
                    width: 15.w,
                    colorFilter: ColorFilter.mode(
                      Colorstheam.white,
                      BlendMode.srcIn,
                    ),
                  ),
                  SizedBox(width: 9.w),
                  Text(
                    controller.appliedPromoCode.value,
                    style: TextStyle(
                      fontSize: 12.sp,
                      letterSpacing: 0.6,
                      fontFamily: "DMSans",
                      color: Colorstheam.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 14.w),
                  GestureDetector(
                    onTap: controller.cartController.isApplyingPromoCode.value ? null : controller.removePromoCode,
                    child: SvgPicture.asset(
                      "asset/svg/close1.svg",
                      height: 13.h,
                      width: 13.w,
                      colorFilter: ColorFilter.mode(
                        Colorstheam.white,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
  Widget _buildDeliveryAddressSection(BuildContext context) {
    return Obx(() {
      final isLoggedIn = controller.isLoggedIn.value;

      final isLoading = controller.isLoadingAddresses.value;

      final isUpdating =
          controller.isUpdatingShippingAddress.value;

      final isConfirmed =
          controller.isAddressSelected.value;

      final address =
          controller.selectedShippingAddress.value;

      final error = controller.addressError.value;

      final isBusy = isLoading ||
          isUpdating ||
          controller.isCheckoutLoading.value ||
          controller.cartController.isUpdating.value ||
          controller.cartController.isLoading.value ||
          controller.cartController.isApplyingPromoCode.value;

      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colorstheam.white,
            border: Border.all(
              color: Colorstheam.clusterwhite,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 18.sp,
                    color: Colorstheam.nobelblack,
                  ),
                  SizedBox(width: 7.w),
                  Text(
                    Apptext.deliveryto,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w600,
                      color: Colorstheam.dimgrey,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "DELIVERY ADDRESS",
                    style: TextStyle(
                      fontSize: 9.sp,
                      letterSpacing: 1,
                      fontFamily: "DMSans",
                      color: Colorstheam.dimgrey,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 14.h),

              if (!isLoggedIn)
                Text(
                  "Enter your shipping address at checkout.",
                  style: TextStyle(
                    fontSize: 13.sp,
                    height: 1.5,
                    fontFamily: "DMSans",
                    color: Colorstheam.dimgrey,
                  ),
                )

              else if (isLoading)
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 20.h,
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 22.w,
                      height: 22.w,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                )

              else if (error.isNotEmpty) ...[
                  Text(
                    error,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: "DMSans",
                      color: Colorstheam.dimgrey,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  _buildAddressAction(
                    title: "RETRY",
                    onTap: controller.loadShippingAddresses,
                  ),
                ]

                else if (address == null) ...[
                    Text(
                      "You don't have any saved shipping addresses.",
                      style: TextStyle(
                        fontSize: 13.sp,
                        height: 1.5,
                        fontFamily: "DMSans",
                        color: Colorstheam.dimgrey,
                      ),
                    ),

                    SizedBox(height: 14.h),

                    _buildAddressAction(
                      title: "+ ADD NEW ADDRESS",
                      onTap: isBusy
                          ? null
                          : _openAddNewAddress,
                    ),
                  ]

                  else ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              address['name']?.toString() ?? '',
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontFamily: "Urbanist",
                                fontWeight: FontWeight.w700,
                                color: Colorstheam.nobelblack,
                              ),
                            ),
                          ),

                          _buildAddressAction(
                            title: "CHANGE",
                            onTap: isBusy
                                ? null
                                : () => _showShippingAddressSheet(
                              context,
                            ),
                          ),
                        ],
                      ),

                      if (address['isDefault'] == true) ...[
                        SizedBox(height: 6.h),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          color: Colorstheam.clusterwhite,
                          child: Text(
                            "DEFAULT ADDRESS",
                            style: TextStyle(
                              fontSize: 9.sp,
                              letterSpacing: 0.6,
                              fontFamily: "DMSans",
                              fontWeight: FontWeight.w700,
                              color: Colorstheam.nobelblack,
                            ),
                          ),
                        ),
                      ],

                      SizedBox(height: 10.h),

                      Text(
                        _formatShippingAddress(address),
                        style: TextStyle(
                          height: 1.6,
                          fontSize: 12.sp,
                          fontFamily: "DMSans",
                          color: Colorstheam.dimgrey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(height: 14.h),

                      Divider(
                        height: 1,
                        color: Colorstheam.clusterwhite,
                      ),

                      SizedBox(height: 12.h),

                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: isBusy || isConfirmed
                            ? null
                            : () async {
                          HapticFeedback.lightImpact();

                          _cartViewLog(
                            'CONFIRM DELIVERY ADDRESS tapped',
                          );

                          await controller
                              .confirmShippingAddress();
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 18.w,
                              height: 18.w,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isConfirmed
                                      ? Colorstheam.nobelblack
                                      : Colorstheam.grey,
                                  width: 1.3,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: isUpdating
                                  ? SizedBox(
                                width: 11.w,
                                height: 11.w,
                                child:
                                CircularProgressIndicator(
                                  strokeWidth: 1.3,
                                  color:
                                  Colorstheam.nobelblack,
                                ),
                              )
                                  : isConfirmed
                                  ? Icon(
                                Icons.check,
                                size: 13.sp,
                                color:
                                Colorstheam.nobelblack,
                              )
                                  : null,
                            ),

                            SizedBox(width: 9.w),

                            Expanded(
                              child: Text(
                                isUpdating
                                    ? "Confirming delivery address..."
                                    : isConfirmed
                                    ? "Delivery address confirmed"
                                    : "Use this address for delivery",
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontFamily: "DMSans",
                                  color: Colorstheam.dimgrey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (controller.cartController.shippingError
                          .value.isNotEmpty) ...[
                        SizedBox(height: 10.h),
                        Text(
                          controller.cartController
                              .shippingError.value,
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontFamily: "DMSans",
                            color: Colorstheam.dimgrey,
                          ),
                        ),
                      ],
                    ],
            ],
          ),
        ),
      );
    });
  }
  String _formatShippingAddress(
      Map<String, dynamic> address,
      ) {
    String read(String key) {
      return address[key]?.toString().trim() ?? '';
    }

    final street = [
      read('address1'),
      read('address2'),
    ].where((value) => value.isNotEmpty).join(', ');

    final location = [
      read('city'),
      read('province'),
      read('zip'),
    ].where((value) => value.isNotEmpty).join(', ');

    return [
      read('company'),
      street,
      location,
      read('country').isNotEmpty
          ? read('country')
          : read('countryCode'),
      read('phone'),
    ].where((value) => value.isNotEmpty).join('\n');
  }Widget _buildAddressAction({
    required String title,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null
          ? null
          : () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 13.w,
          vertical: 7.h,
        ),
        decoration: BoxDecoration(
          border: Border.all(
            color: onTap == null
                ? Colorstheam.grey
                : Colorstheam.nobelblack,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 10.sp,
            letterSpacing: 0.7,
            fontFamily: "DMSans",
            fontWeight: FontWeight.bold,
            color: onTap == null
                ? Colorstheam.grey
                : Colorstheam.nobelblack,
          ),
        ),
      ),
    );
  }
  void _openAddNewAddress() {
    if (controller.isClosed ||
        !controller.isLoggedIn.value ||
        controller.isLoadingAddresses.value ||
        controller.isUpdatingShippingAddress.value ||
        controller.isCheckoutLoading.value ||
        controller.cartController.isUpdating.value ||
        controller.cartController.isLoading.value ||
        controller.cartController.isApplyingPromoCode.value ||
        controller.isApplyingPromoCode.value) {
      _cartViewLog(
        'Add New Address blocked: Operation unavailable.',
      );
      return;
    }

    final bottomNav =
    Get.find<Bottomnavigationcontroller>();

    if (bottomNav.currentPage.value != PageType.viewcart ||
        bottomNav.selectedIndex.value != 0) {
      return;
    }

    _cartViewLog(
      '========== ADD NEW ADDRESS TAPPED ==========',
    );

    _cartViewLog('Navigation source: CART');

    bottomNav.openSaveAddress(
      source: SaveAddressSource.cart,
    );
  }
  Future<void> _showShippingAddressSheet(
      BuildContext context,
      ) async {
    if (controller.shippingAddresses.isEmpty ||
        controller.isUpdatingShippingAddress.value ||
        controller.isLoadingAddresses.value ||
        controller.isCheckoutLoading.value) {
      return;
    }

    _cartViewLog('CHANGE SHIPPING ADDRESS tapped');

// Distinguish Add New Address from an existing Shopify address ID.
    const addNewAddressAction = '__ADD_NEW_ADDRESS__';

    String temporarySelectedId =
        controller.selectedShippingAddressId.value;
    final addresses = controller.shippingAddresses
        .map((address) =>
    Map<String, dynamic>.from(address))
        .toList();

    final selectedId = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colorstheam.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(16.r),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                  MediaQuery.of(context).size.height * 0.8,
                ),
                child: Padding(
                  padding: EdgeInsets.all(20.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36.w,
                          height: 4.h,
                          decoration: BoxDecoration(
                            color: Colorstheam.lightgrey,
                            borderRadius:
                            BorderRadius.circular(10.r),
                          ),
                        ),
                      ),

                      SizedBox(height: 20.h),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Select Shipping Address",
                              style: TextStyle(
                                fontSize: 20.sp,
                                fontFamily: "Urbanist",
                                fontWeight: FontWeight.w700,
                                color:
                                Colorstheam.nobelblack,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                            },
                            child: Icon(
                              Icons.close,
                              size: 22.sp,
                              color: Colorstheam.nobelblack,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 6.h),

                      Text(
                        "Choose an address for your current order.",
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: "DMSans",
                          color: Colorstheam.dimgrey,
                        ),
                      ),

                      SizedBox(height: 20.h),

                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: addresses.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: 12.h),
                          itemBuilder: (context, index) {
                            final address = addresses[index];

                            final id =
                                address['id']?.toString() ?? '';

                            final isSelected =
                                temporarySelectedId == id;

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.lightImpact();

                                setSheetState(() {
                                  temporarySelectedId = id;
                                });

                                _cartViewLog(
                                  'Shipping address option '
                                      'selected: $index',
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.all(14.w),
                                decoration: BoxDecoration(
                                  color: Colorstheam.white,
                                  border: Border.all(
                                    color: isSelected
                                        ? Colorstheam.nobelblack
                                        : Colorstheam.clusterwhite,
                                    width:
                                    isSelected ? 1.4 : 1,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      isSelected
                                          ? Icons
                                          .radio_button_checked
                                          : Icons
                                          .radio_button_unchecked,
                                      size: 20.sp,
                                      color:
                                      Colorstheam.nobelblack,
                                    ),

                                    SizedBox(width: 12.w),

                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,
                                        children: [
                                          Text(
                                            address['name']
                                                ?.toString() ??
                                                '',
                                            style: TextStyle(
                                              fontSize: 15.sp,
                                              fontFamily:
                                              "Urbanist",
                                              fontWeight:
                                              FontWeight.w700,
                                              color: Colorstheam
                                                  .nobelblack,
                                            ),
                                          ),

                                          if (address['isDefault'] ==
                                              true) ...[
                                            SizedBox(height: 5.h),
                                            Text(
                                              "DEFAULT ADDRESS",
                                              style: TextStyle(
                                                fontSize: 9.sp,
                                                letterSpacing: 0.6,
                                                fontFamily:
                                                "DMSans",
                                                fontWeight:
                                                FontWeight.w700,
                                                color: Colorstheam
                                                    .dimgrey,
                                              ),
                                            ),
                                          ],

                                          SizedBox(height: 7.h),

                                          Text(
                                            _formatShippingAddress(
                                              address,
                                            ),
                                            style: TextStyle(
                                              fontSize: 12.sp,
                                              height: 1.5,
                                              fontFamily:
                                              "DMSans",
                                              color: Colorstheam
                                                  .dimgrey,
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
                      ),
                      SizedBox(height: 16.h),

                      SizedBox(
                        width: double.infinity,
                        height: 44.h,
                        child: AnimatedButton(
                          onTap: () {
                            HapticFeedback.lightImpact();

                            _cartViewLog(
                              'ADD NEW ADDRESS tapped from shipping address sheet.',
                            );

                            // Close the sheet before navigating.
                            Navigator.of(sheetContext).pop(
                              addNewAddressAction,
                            );
                          },
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colorstheam.white,
                              border: Border.all(
                                color: Colorstheam.nobelblack,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add,
                                  size: 18.sp,
                                  color: Colorstheam.nobelblack,
                                ),

                                SizedBox(width: 7.w),

                                Text(
                                  "ADD NEW ADDRESS",
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    letterSpacing: 0.7,
                                    fontFamily: "DMSans",
                                    fontWeight: FontWeight.w700,
                                    color: Colorstheam.nobelblack,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 20.h),

                      SizedBox(
                        width: double.infinity,
                        height: 46.h,
                        child: AnimatedButton(
                          onTap: () {

                            if (temporarySelectedId.isEmpty) {
                              return;
                            }

                            HapticFeedback.lightImpact();

                            Navigator.of(sheetContext).pop(
                              temporarySelectedId,
                            );
                          },
                          child: Container(
                            color: Colorstheam.nobelblack,
                            alignment: Alignment.center,
                            child: Text(
                              "Confirm Shipping Address",
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: "Urbanist",
                                fontWeight: FontWeight.w700,
                                color: Colorstheam.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (selectedId == null) {
      _cartViewLog(
        'Shipping address selection cancelled.',
      );
      return;
    }

    if (!context.mounted || controller.isClosed) {
      return;
    }

    if (selectedId == addNewAddressAction) {
      _cartViewLog(
        'Shipping address sheet closed for Add New Address.',
      );

      _openAddNewAddress();

      return;
    }

// Existing address selection flow remains unchanged.
    controller.selectShippingAddress(selectedId);

    _cartViewLog(
      'Shipping address selection completed.',
    );
  }
  Widget _buildCartItemCard(Map item, int index, BuildContext context) {
    final price = double.tryParse(item["price"]?.toString() ?? "0") ?? 0.0;
    final currencyCode = item["currencyCode"]?.toString() ?? "USD";
    final imageUrl = (item["image"] ?? item["featuredImage"]?["url"] ?? "").toString().trim();
    final isValidImage = imageUrl.startsWith("https://") || imageUrl.startsWith("http://");
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Stack(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.zero,
                child: isValidImage
                    ? Image.network(
                        imageUrl,
                        width: 112.w,
                        height: 126.h,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _buildImagePlaceholder(),
                      )
                    : _buildImagePlaceholder(),
              ),
              Positioned(
                top: 6.h,
                left: 6.w,
                child: GestureDetector(
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    _cartViewLog('REMOVE tapped: ${item["name"] ?? item["title"]}, index: $index',);
                    await controller.removeItem(index);
                    _cartViewLog('Remove action completed for index: $index');
                  },
                  child: Container(
                    padding: EdgeInsets.all(5.w),
                    color: Colorstheam.white,
                    child: SvgPicture.asset(
                      "asset/svg/bin.svg",
                      width: 12.w,
                      height: 12.w,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(width: 13.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(item["name"]?.toString() ?? item["title"]?.toString() ?? "Product Name",
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    height: 1.3,
                    fontSize: 15.sp,
                    fontFamily: "Urbanist",
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.nobelblack,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  '$currencyCode ${price.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: "DMSans",
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.nobelblack,
                  ),
                ),
                SizedBox(height: 14.h),
                Obx(() {
                  final currentItem = controller.cartController.cartItems[index];
                  final quantity = int.tryParse(currentItem["quantity"]?.toString() ?? "1",) ?? 1;
                  final lineId = currentItem["lineId"]?.toString() ?? '';
                  final isUpdating = controller.cartController.isUpdating.value;
                  final isThisItemAnimating = controller.animatingLineId.value == lineId;
                  return AnimatedScale(
                    scale: isThisItemAnimating ? 0.94 : 1.0,
                    duration: const Duration(milliseconds: 150),
                    curve: Curves.easeInOut,
                    child: Container(
                      height: 30.h,
                      width: 88.w,
                      decoration: BoxDecoration(
                        color: Colorstheam.white,
                        border: Border.all(
                          color: Colorstheam.nobelblack,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: _buildQuantityAction(
                              icon: "asset/svg/minimize.svg",
                              enabled: !isUpdating,
                              onTap: () {
                                _cartViewLog('DECREASE tapped: ${item["name"]}, index: $index');
                                controller.decrementQuantity(index);
                              },
                            ),
                          ),
                          Container(
                            width: 28.w,
                            height: double.infinity,
                            color: Colorstheam.white,
                            alignment: Alignment.center,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              transitionBuilder: (child, animation) {
                                return ScaleTransition(
                                  scale: animation,
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                );
                              },
                              child: Text(
                                quantity.toString(),
                                key: ValueKey('$lineId-$quantity'),
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontFamily: "Urbanist",
                                  fontWeight: FontWeight.w500,
                                  color: Colorstheam.nobelblack,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _buildQuantityAction(
                              icon: "asset/svg/plus.svg",
                              enabled: !isUpdating,
                              onTap: () {
                                _cartViewLog('INCREASE tapped: ${item["name"]}, index: $index');
                                controller.incrementQuantity(index);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildQuantityAction({required String icon, required bool enabled, required VoidCallback onTap,}) {
    return Material(
      color: Colorstheam.white,
      child: InkWell(
        onTap: enabled ? onTap : null,
        splashColor: Colorstheam.clusterwhite,
        highlightColor: Colorstheam.clusterwhite,
        child: SizedBox.expand(child: Center(child: SvgPicture.asset(icon))),
      ),
    );
  }
  Widget _buildImagePlaceholder() {
    return Container(
      width: 120.w,
      height: 120.h,
      color: Colorstheam.lightgrey,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: Colorstheam.grey),
    );
  }
  Widget _buildHorizontalProductList(BuildContext context) {
    final screensize = MediaQuery.of(context).size;
    final cartController = controller.cartController;
    return Obx(() {
      final products = cartController.recommendedProducts;
      if (cartController.isLoadingRecommendations.value) {
        return SizedBox(
          height: 250.h,
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      if (products.isEmpty) {
        return const SizedBox.shrink();
      }
      return SizedBox(
        height: 250.h,
        child: ListView.separated(
          padding: EdgeInsets.symmetric(horizontal: screensize.width * 0.04),
          scrollDirection: Axis.horizontal,
          itemCount: products.length,
          separatorBuilder: (_, _) => SizedBox(width: 14.w),
          itemBuilder: (context, index) {
            final item = products[index];
            final name = (item['name'] ?? item['title'] ?? '').toString();
            final image = (item['image'] ?? '').toString();
            final price = double.tryParse((item['price'] ?? '0').toString()) ?? 0.0;
            return SizedBox(
              width: 170.w,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Stack(
                    children: <Widget>[
                      Container(
                        height: 155.h,
                        width: 170.w,
                        color: Colorstheam.lightgrey,
                        child: image.isNotEmpty
                            ? Image.network(
                                image,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) {
                                  return Center(
                                    child: Icon(
                                      Icons.image_outlined,
                                      size: 32.sp,
                                      color: Colorstheam.grey,
                                    ),
                                  );
                                },
                              )
                            : Center(
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 32.sp,
                                  color: Colorstheam.grey,
                                ),
                              ),
                      ),
                      Positioned(
                        top: 9.h,
                        right: 9.w,
                        child: Container(
                          height: 30.w,
                          width: 30.w,
                          decoration: BoxDecoration(
                            color: Colorstheam.white,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.favorite_border,
                            size: 16.sp,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 9.h),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w600,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                  SizedBox(height: 7.h),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '\$${price.toStringAsFixed(2)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: "Urbanist",
                            fontWeight: FontWeight.w800,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                      ),
                      SizedBox(width: 5.w),
                      GestureDetector(
                        onTap: () {
                          cartController.addRecommendedProduct(item);
                        },
                        child: Container(
                          height: 30.h,
                          padding: EdgeInsets.symmetric(horizontal: 13.w),
                          decoration: BoxDecoration(
                            color: Colorstheam.nobelblack,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            "ADD",
                            style: TextStyle(
                              fontSize: 10.sp,
                              letterSpacing: 0.8,
                              fontFamily: "DMSans",
                              color: Colorstheam.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }
  Widget _buildHorizontalProductList1(BuildContext context) {
    final cartController = controller.cartController;
    return Obx(() {
      final products = cartController.recommendedProducts;
      if (products.isEmpty) {
        return const SizedBox.shrink();
      }
      return SizedBox(
        height: 228.h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: products.length,
          separatorBuilder: (_, _) => SizedBox(width: 12.w),
          itemBuilder: (context, index) {
            final product = products[index];
            final name = product['name']?.toString() ?? product['title']?.toString() ?? 'Product';
            final imageUrl = product['image']?.toString().isNotEmpty == true ? product['image'].toString() : product['featuredImage']?['url']?.toString() ?? '';
            final price = product['price']?.toString() ?? product['priceRange']?['minVariantPrice']?['amount']?.toString() ?? '0.00';
            final currencyCode = product['currencyCode']?.toString() ?? product['priceRange']?['minVariantPrice']?['currencyCode']?.toString() ?? 'USD';
            return SizedBox(
              width: 176.w,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Stack(
                    children: <Widget>[
                      Container(
                        height: 176.h,
                        width: 176.w,
                        color: Colorstheam.clusterwhite,
                        child: imageUrl.isNotEmpty
                            ? Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Center(child: Icon(Icons.image)),
                              )
                            : const Center(child: Icon(Icons.image)),
                      ),
                      Positioned(
                        top: 6.w,
                        right: 6.w,
                        child: Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            color: Colorstheam.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.favorite_border,
                            size: 14.sp,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 6.w,
                        right: 6.w,
                        child: GestureDetector(
                          onTap: () {
                            cartController.addRecommendedProduct(product);
                          },
                          child: Container(
                            padding: EdgeInsets.all(7.w),
                            decoration: BoxDecoration(
                              color: Colorstheam.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add,
                              size: 18.sp,
                              color: Colorstheam.nobelblack,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w600,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '$currencyCode $price',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.bold,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }
  Widget _buildPriceDetailsSection(BuildContext context) {
    final cartController = controller.cartController;
    const double freeShippingThreshold = 500.00;
    return Obx(() {
      final double subtotal = cartController.subtotal;
      final double total = cartController.total;
      final int quantity = cartController.totalQuantity;
      final double remaining = (freeShippingThreshold - subtotal).clamp(0.0, freeShippingThreshold,);
      final double progress = (subtotal / freeShippingThreshold).clamp(0.0, 1.0,);
      final bool freeShippingUnlocked = subtotal >= freeShippingThreshold;
      double shippingCharges = 0.0;
      bool hasShippingOption = false;
      for (final group in cartController.deliveryGroups) {
        final selectedOption = group['selectedDeliveryOption'] as Map?;
        if (selectedOption != null) {
          final estimatedCost = selectedOption['estimatedCost'] as Map?;
          if (estimatedCost != null) {
            shippingCharges += double.tryParse(estimatedCost['amount']?.toString() ?? '0') ?? 0.0;
            hasShippingOption = true;
          }
        }
      }
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(color: Colorstheam.clusterwhite),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.local_shipping_outlined,
                        size: 20.sp,
                        color: Colorstheam.nobelblack,
                      ),
                      SizedBox(width: 9.w),
                      Expanded(
                        child: Text(
                          freeShippingUnlocked ? "You've unlocked free shipping!" : "Spend \$${remaining.toStringAsFixed(2)} more to reach free shipping!",
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontFamily: "DMSans",
                            fontWeight: FontWeight.w700,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: Container(
                      height: 7.h,
                      width: double.infinity,
                      color: Colorstheam.white,
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(color: Colorstheam.nobelblack),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 22.h),
            Text(
              "Price Details",
              style: TextStyle(
                fontSize: 19.sp,
                fontFamily: "Urbanist",
                fontWeight: FontWeight.w700,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 14.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  "Subtotal ($quantity ${quantity == 1 ? 'item' : 'items'})",
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: "DMSans",
                    color: Colorstheam.dimgrey,
                  ),
                ),
                Text(
                  "\$${subtotal.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: "DMSans",
                    fontWeight: FontWeight.w600,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  "Shipping Charges",
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: "DMSans",
                    color: Colorstheam.dimgrey,
                  ),
                ),
                Text(
                  !hasShippingOption
                      ? "Calculated after address"
                      : shippingCharges == 0
                      ? "FREE"
                      : "\$${shippingCharges.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: "DMSans",
                    fontWeight: FontWeight.w600,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            Divider(height: 1, color: Colorstheam.clusterwhite),
            SizedBox(height: 14.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  "Estimated total",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: "Urbanist",
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.nobelblack,
                  ),
                ),
                Text(
                  "\$${total.toStringAsFixed(2)} USD",
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontFamily: "Urbanist",
                    fontWeight: FontWeight.w800,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ],
            ),
            SizedBox(height: 7.h),
            Text(
              "Taxes and final shipping charges may be confirmed at checkout.",
              style: TextStyle(
                fontSize: 11.sp,
                fontFamily: "DMSans",
                color: Colorstheam.dimgrey,
              ),
            ),
          ],
        ),
      );
    });
  }
  Widget _buildBottomCheckoutBar() {
    final cartController = controller.cartController;
    return Obx(() {
      final total = cartController.total;
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: Colorstheam.white,
          border: Border(
            top: BorderSide(color: Colorstheam.clusterwhite, width: 1),
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    "TOTAL AMOUNT",
                    style: TextStyle(
                      fontSize: 10.sp,
                      letterSpacing: 0.8,
                      fontFamily: "DMSans",
                      color: Colorstheam.dimgrey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    "\$${total.toStringAsFixed(2)}",
                    style: TextStyle(
                      fontSize: 21.sp,
                      fontFamily: "Urbanist",
                      fontWeight: FontWeight.w800,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Obx(() {
                final isLoading = controller.isCheckoutLoading.value;
                return AnimatedButton(
                  onTap: () async {
                    HapticFeedback.lightImpact();

                    _cartViewLog('PROCEED TO PAY tapped');

                    if (isLoading) {
                      _cartViewLog('Checkout blocked: already loading');
                      return;
                    }

                    if (cartController.cartItems.isEmpty) {
                      _cartViewLog('Checkout blocked: cart is empty');
                      return;
                    }

                    controller.isCheckoutLoading.value = true;

                    try {
                      final checkoutUrl = cartController.checkoutUrl.value.trim();

                      _cartViewLog('Checkout URL available: ${checkoutUrl.isNotEmpty}');

                      if (checkoutUrl.isEmpty) {
                        _cartViewLog('Checkout FAILED: checkout URL is empty');
                        return;
                      }

                      final uri = Uri.tryParse(checkoutUrl);

                      if (uri == null ||
                          !uri.hasScheme ||
                          !uri.hasAuthority ||
                          uri.scheme != "https") {
                        _cartViewLog('Checkout FAILED: invalid or non-HTTPS URL');
                        return;
                      }

                      _cartViewLog('Checkout URL validation successful');
                      _cartViewLog('Opening CheckoutWebView');

                      Get.to(
                            () => CheckoutWebView(checkoutUrl: checkoutUrl),
                        transition: Transition.rightToLeft,
                        duration: const Duration(milliseconds: 300),
                      );
                    } catch (e, stackTrace) {
                      _cartViewLog('Checkout ERROR: $e');
                      debugPrintStack(stackTrace: stackTrace);
                    } finally {
                      controller.isCheckoutLoading.value = false;
                      _cartViewLog('Checkout loading completed');
                    }
                  },
                  child: Container(
                    height: 46.h,
                    color: Colorstheam.nobelblack,
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: isLoading
                          ? Row(
                              key: const ValueKey("loading"),
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                SizedBox(
                                  width: 15.w,
                                  height: 15.w,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colorstheam.white,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 7.w),
                                Flexible(
                                  child: Text(
                                    "Preparing Checkout...",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontFamily: "Urbanist",
                                      color: Colorstheam.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              key: const ValueKey("checkout"),
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  "Proceed to Pay",
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontFamily: "Urbanist",
                                    color: Colorstheam.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 7.w),
                                Icon(
                                  Icons.arrow_forward,
                                  size: 16.sp,
                                  color: Colorstheam.white,
                                ),
                              ],
                            ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      );
    });
  }
  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        final bottomNav = Get.find<Bottomnavigationcontroller>();
        bottomNav.selectedIndex.value = 0;
        bottomNav.currentPage.value = PageType.home;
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