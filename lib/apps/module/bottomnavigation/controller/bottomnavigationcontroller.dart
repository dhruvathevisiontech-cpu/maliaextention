import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/model/kajabi_course_details_model.dart';
import 'package:maliaextention/apps/module/EducationScreen/inpersondetails/controller/inpersondetailscontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/inpersondetails/view/inpersondetailsview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/livewebinar/controller/livewebinarcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/livewebinar/view/livewebinarview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/livewebinardetails/controller/livewebinardetailscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/livewebinardetails/view/livewebinardetailsview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycourses/controller/mycoursecontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycourses/view/mycourseview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycoursesdetails/controller/mycoursesdetailscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycoursesdetails/view/mycoursedetailsview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mylesson/controller/mylessoncontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mylesson/view/mylessonview.dart';
import 'package:maliaextention/apps/module/CollectionScreen/collection/controller/collectioncontroller.dart';
import 'package:maliaextention/apps/module/CollectionScreen/collection/view/collectionview.dart';
import 'package:maliaextention/apps/module/CollectionScreen/collectionlist/controller/collectionlistcontroller.dart';
import 'package:maliaextention/apps/module/CollectionScreen/collectionlist/view/collectionlistview.dart';
import 'package:maliaextention/apps/module/CollectionScreen/filter/controller/filtercontroller.dart';
import 'package:maliaextention/apps/module/CollectionScreen/filter/view/filterview.dart';
import 'package:maliaextention/apps/module/CollectionScreen/productdetails/controller/productdetailscontroller.dart';
import 'package:maliaextention/apps/module/CollectionScreen/productdetails/view/productdetailsview.dart';
import 'package:maliaextention/apps/module/EducationScreen/InPerson/controller/inpersoncontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/InPerson/view/inpersonview.dart';
import 'package:maliaextention/apps/module/EducationScreen/education/controller/educationcontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/education/view/educationview.dart';
import 'package:maliaextention/apps/module/EducationScreen/hostclass/controller/hostclasscontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/hostclass/view/hostclassview.dart';
import 'package:maliaextention/apps/module/EducationScreen/onlinetraining/controller/onlinetrainingcontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/onlinetraining/view/onlinetrainingview.dart';
import 'package:maliaextention/apps/module/EducationScreen/onlinetrainingviewclass/controller/onlinetrainingviewclasscontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/onlinetrainingviewclass/view/onlinetrainingviewclass.dart';
import 'package:maliaextention/apps/module/EducationScreen/viewclass/controller/viewclasscontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/viewclass/view/viewclass.dart';
import 'package:maliaextention/apps/module/HomemainScreen/homescreen/view/homeview.dart';
import 'package:maliaextention/apps/module/HomemainScreen/orderplace/controller/orderplacecontroller.dart';
import 'package:maliaextention/apps/module/HomemainScreen/orderplace/view/orderplaceview.dart';
import 'package:maliaextention/apps/module/HomemainScreen/search/controller/searchcontroller.dart';
import 'package:maliaextention/apps/module/HomemainScreen/search/view/searchview.dart';
import 'package:maliaextention/apps/module/HomemainScreen/viewcart/controller/viewcartcontroller.dart';
import 'package:maliaextention/apps/module/HomemainScreen/viewcart/view/viewcart.dart';
import 'package:maliaextention/apps/module/ProfileScreen/aboutus/controller/aboutuscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/aboutus/view/aboutusview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/addresslist/controller/addresslistcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/addresslist/view/addresslistview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/blog/controller/blogcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/blog/view/blogview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/contactus/controller/contactuscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/contactus/view/contactusview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/deleteaccount/controller/deleteaccountcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/deleteaccount/view/deleteaccountview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/editaddress/controller/editaddresscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/editaddress/view/editaddressview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/educationfaq/controller/educationfaqcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/educationfaq/view/educationfaqview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/faqlist/controller/faqlistcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/faqlist/view/faqlistview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/gallary/controller/gallarycontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/gallary/view/gallaryview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/orderhistory/controller/orderhistorycontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/orderhistory/view/orderhistoryview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/policy/controller/policycontoller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/policy/view/policyview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/privacypolicy/controller/privacypolicycontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/privacypolicy/view/privacypolicyview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/profile/controller/profilecontroller.dart';
import 'package:maliaextention/apps/model/webinarmodel.dart';
import 'package:maliaextention/apps/module/ProfileScreen/profile/view/profileview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/profiledetails/controller/profiledetailscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/profiledetails/view/profiledetailsview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/returnandrefund/controller/returnandrefundcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/returnandrefund/view/returnandrefundview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/salonlocator/controller/salonlocatorcontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/salonlocator/view/salonlocatorview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/saveaddress/controller/saveaddresscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/saveaddress/view/saveaddressview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/shippingpolicy/controller/shippingpolicycontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/shippingpolicy/view/shippingpolicyview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/termsandservice/controller/termsandservicecontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/termsandservice/view/termsandserviceview.dart';
import 'package:maliaextention/apps/module/ProfileScreen/vieworder/controller/viewordercontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/vieworder/view/vieworder.dart';
import 'package:maliaextention/apps/module/WishlistScreen/wishlist/view/wishlistview.dart';

enum PageType {
  home,
  list,
  search,
  collection,
  collectionlist,
  productdetails,
  education,
  inperson,
  viewclass,
  onlinetraing,
  onlinetrainingviewclass,
  hostclass,
  profile,
  wishlist,
  viewcart,
  addresslist,
  saveaddress,
  orderplace,
  orderhistory,
  vieworder,
  salonlocator,
  filter,
  contactus,
  faqlist,
  educationfaq,
  policy,
  privacypolicy,
  shippingpolicy,
  returnandrefundpolicy,
  termsandservice,
  educationbundle,
  profiledetails,
  gallary,
  blog,
  aboutus,
  deleteaccount,
  editaddress,
  mycourse,
  mycoursedetails,
  mylesson,
  livewebinar,
  livewebinardetails,
  inpersondetails
}
enum SaveAddressSource {
  profile,
  cart,
}
enum NavigationSource {
  productList,
  settings,
  education,
  home,
  profile,
  unknown,
}

class Bottomnavigationcontroller extends GetxController {
  var selectedIndex = 0.obs;
  var currentPage = PageType.list.obs;
  // Save Address navigation source.
  final Rx<SaveAddressSource> saveAddressSource =
      SaveAddressSource.profile.obs;

// Newly created address waiting to be selected in Cart.
  final RxString pendingCartShippingAddressId = ''.obs;
  final RxString selectedCourseId = ''.obs;
  var selectedCollectionIndex = 0.obs;
  var selectedCollectionName = ''.obs;
  final RxSet<int> visitedTabs = <int>{0}.obs;
  final Rxn<Map<String, String>> selectedProduct = Rxn<Map<String, String>>();
  final Rxn<KajabiLesson> selectedLesson = Rxn<KajabiLesson>();
    final Rxn<Webinar> selectedWebinar = Rxn<Webinar>();
    void openWebinarDetails(Webinar webinar) {
    selectedWebinar.value = webinar;

    if (Get.isRegistered<Livewebinardetailscontroller>()) {
      Get.delete<Livewebinardetailscontroller>(force: true);
    }

    Get.put<Livewebinardetailscontroller>(
      Livewebinardetailscontroller(webinar: webinar),
    );

    currentPage.value = PageType.livewebinardetails;
  }
  void openLesson(KajabiLesson lesson) {
    debugPrint('========== OPEN LESSON ==========');
    debugPrint('Lesson ID: ${lesson.id}');
    debugPrint('Title: ${lesson.title}');
    debugPrint('Description: ${lesson.description}');
    debugPrint('Duration: ${lesson.duration}');
    debugPrint('Media URL: ${lesson.mediaUrl}');
    debugPrint('=================================');

    selectedLesson.value = lesson;

    if (Get.isRegistered<Mylessoncontroller>()) {
      Get.delete<Mylessoncontroller>(force: true);
    }

    Get.put<Mylessoncontroller>(Mylessoncontroller(lesson: lesson));

    currentPage.value = PageType.mylesson;
  }

  void openCourseDetails(String courseId) {
    if (courseId.isEmpty) {
      debugPrint('Course ID is empty. Cannot open course details.');
      return;
    }

    selectedCourseId.value = courseId;

    // Remove the previous details controller, if any.
    if (Get.isRegistered<Mycoursesdetailscontroller>()) {
      Get.delete<Mycoursesdetailscontroller>(force: true);
    }

    // Create a fresh controller for the selected course.
    Get.put<Mycoursesdetailscontroller>(
      Mycoursesdetailscontroller(courseId: courseId),
    );

    currentPage.value = PageType.mycoursedetails;
  }

  void openProductDetails(Map<String, String> product) {
    selectedProduct.value = product;
    if (!Get.isRegistered<Productdetailscontroller>()) {
      Get.put(Productdetailscontroller());
    }
    final productDetailsController = Get.find<Productdetailscontroller>();
    productDetailsController.setProduct(product);
    currentPage.value = PageType.productdetails;
  }
  void openSaveAddress({
    SaveAddressSource source = SaveAddressSource.profile,
  }) {
    debugPrint(
      '[CART ADDRESS QA] ========== OPEN SAVE ADDRESS ==========',
    );

    if (!Get.isRegistered<Saveaddresscontroller>()) {
      Get.put(Saveaddresscontroller());
    }

    final saveController = Get.find<Saveaddresscontroller>();

    if (saveController.isSaving.value) {
      debugPrint(
        '[CART ADDRESS QA] Navigation blocked: Address save in progress.',
      );
      return;
    }

    saveAddressSource.value = source;
    pendingCartShippingAddressId.value = '';

    saveController.resetForm();

    debugPrint(
      '[CART ADDRESS QA] Save address source: ${source.name}',
    );

    debugPrint(
      '[CART ADDRESS QA] Address form reset successfully.',
    );

    selectedIndex.value = 4;
    visitedTabs.add(4);
    currentPage.value = PageType.saveaddress;

    debugPrint(
      '[CART ADDRESS QA] Navigated to Save Address screen.',
    );
  }
  void returnFromSaveAddress({
    String savedAddressId = '',
  }) {
    debugPrint(
      '[CART ADDRESS QA] ========== RETURN FROM SAVE ADDRESS ==========',
    );

    final source = saveAddressSource.value;
    final addressId = savedAddressId.trim();

    debugPrint(
      '[CART ADDRESS QA] Return navigation source: ${source.name}',
    );

    debugPrint(
      '[CART ADDRESS QA] Newly saved address available: '
          '${addressId.isNotEmpty}',
    );

    // Reset source to avoid affecting future Profile navigation.
    saveAddressSource.value = SaveAddressSource.profile;

    if (source == SaveAddressSource.cart) {
      pendingCartShippingAddressId.value = addressId;

      debugPrint(
        '[CART ADDRESS QA] Pending cart address selection: '
            '${addressId.isNotEmpty}',
      );

      selectedIndex.value = 0;
      visitedTabs.add(0);
      currentPage.value = PageType.viewcart;

      debugPrint(
        '[CART ADDRESS QA] Returned to Cart screen.',
      );
    } else {
      pendingCartShippingAddressId.value = '';

      selectedIndex.value = 4;
      visitedTabs.add(4);
      currentPage.value = PageType.addresslist;

      debugPrint(
        '[ADDRESS QA] Returned to Profile address list.',
      );
    }

    debugPrint(
      '[CART ADDRESS QA] ========== RETURN NAVIGATION COMPLETE ==========',
    );
  }
  void changeIndex(int index) {
    NavigationDebug.log(
      'changeIndex START | old=${selectedIndex.value} | new=$index',
    );
    if (index < 0 || index > 4) {
      NavigationDebug.log('INVALID TAB INDEX: $index');
      return;
    }
    selectedIndex.value = index;
    NavigationDebug.log('changeIndex END | selected=${selectedIndex.value}');
    visitedTabs.add(index);
  }

  @override
  void onInit() {
    super.onInit();
    NavigationDebug.log('Bottomnavigationcontroller onInit START');
    ever<int>(selectedIndex, (index) {
      NavigationDebug.log('selectedIndex OBSERVER: $index');
    });
    NavigationDebug.log('Bottomnavigationcontroller onInit END');
  }

  Widget get currentCollectionPage {
    switch (currentPage.value) {
      case PageType.collectionlist:
        if (!Get.isRegistered<Collectionlistcontroller>()) {
          Get.put(Collectionlistcontroller());
        }
        return Collectionlistview();
      case PageType.productdetails:
        if (!Get.isRegistered<Productdetailscontroller>()) {
          Get.put(Productdetailscontroller());
        }
        return Productdetailsview();
      case PageType.filter:
        if (!Get.isRegistered<Filtercontroller>()) {
          Get.put(Filtercontroller());
        }
        return Filterview();
      case PageType.collection:
      default:
        if (!Get.isRegistered<Collectioncontroller>()) {
          Get.put(Collectioncontroller());
        }
        return Collectionview();
    }
  }

  Widget get currentEducationPage {
    switch (currentPage.value) {
      case PageType.inperson:
        if (!Get.isRegistered<Inpersoncontroller>()) {
          Get.put(Inpersoncontroller());
        }
        return Inpersonview();
      case PageType.inpersondetails:
        if (!Get.isRegistered<Inpersondetailscontroller>()) {
          Get.put(Inpersondetailscontroller());
        }
        return Inpersondetailsview();
      case PageType.viewclass:
        if (!Get.isRegistered<Viewclasscontroller>()) {
          Get.put(Viewclasscontroller());
        }
        return Viewclass();
      case PageType.onlinetraing:
        if (!Get.isRegistered<Onlinetrainingcontroller>()) {
          Get.put(Onlinetrainingcontroller());
        }
        return Onlinetrainingview();
      case PageType.onlinetrainingviewclass:
        if (!Get.isRegistered<Onlinetrainingviewclasscontroller>()) {
          Get.put(Onlinetrainingviewclasscontroller());
        }
        return Onlinetrainingviewclass();
      case PageType.education:
      default:
        if (!Get.isRegistered<Educationcontroller>()) {
          Get.put(Educationcontroller());
        }
        return Educationview();
    }
  }

  Widget get currentPofile {
    switch (currentPage.value) {
      case PageType.addresslist:
        if (!Get.isRegistered<Addresslistcontroller>()) {
          Get.put(Addresslistcontroller());
        }
        return Addresslistview();
      case PageType.saveaddress:
        if (!Get.isRegistered<Saveaddresscontroller>()) {
          Get.put(Saveaddresscontroller());
        }
        return Saveaddressview();
      case PageType.orderhistory:
        if (!Get.isRegistered<Orderhistorycontroller>()) {
          Get.put(Orderhistorycontroller());
        }
        return Orderhistoryview();
      case PageType.salonlocator:
        if (!Get.isRegistered<Salonlocatorcontroller>()) {
          Get.put(Salonlocatorcontroller());
        }
        return Salonlocatorview();
      case PageType.hostclass:
        if (!Get.isRegistered<Hostclasscontroller>()) {
          Get.put(Hostclasscontroller());
        }
        return Hostclassview();
      case PageType.faqlist:
        if (!Get.isRegistered<Faqlistcontroller>()) {
          Get.put(Faqlistcontroller());
        }
        return Faqlistview();
      case PageType.editaddress:
        if (!Get.isRegistered<Editaddresscontroller>()) {
          Get.put(Editaddresscontroller());
        }
        return Editaddressview();
      case PageType.livewebinardetails:
        final webinar = selectedWebinar.value;

        if (webinar == null) {
          currentPage.value = PageType.livewebinar;
          return Livewebinarview();
        }

        if (!Get.isRegistered<Livewebinardetailscontroller>()) {
          Get.put<Livewebinardetailscontroller>(
            Livewebinardetailscontroller(webinar: webinar),
          );
        }

        return const Livewebinardetailsview();
      case PageType.contactus:
        if (!Get.isRegistered<Contactuscontroller>()) {
          Get.put(Contactuscontroller());
        }
        return Contactusview();
      case PageType.vieworder:
        if (!Get.isRegistered<Viewordercontroller>()) {
          Get.put(Viewordercontroller());
        }
        return Vieworder();
      case PageType.educationfaq:
        if (!Get.isRegistered<Educationfaqcontroller>()) {
          Get.put(Educationfaqcontroller());
        }
        return Educationfaqview();
      case PageType.livewebinar:
        if (!Get.isRegistered<Livewebinarcontroller>()) {
          Get.put(Livewebinarcontroller());
        }
        return Livewebinarview();
      case PageType.policy:
        if (!Get.isRegistered<Policycontoller>()) {
          Get.put(Policycontoller());
        }
        return Policyview();
      case PageType.privacypolicy:
        if (!Get.isRegistered<Privacypolicycontroller>()) {
          Get.put(Privacypolicycontroller());
        }
        return Privacypolicyview();
      case PageType.mycourse:
        if (!Get.isRegistered<Mycoursecontroller>()) {
          Get.put(Mycoursecontroller());
        }
        return Mycourseview();
      case PageType.mycoursedetails:
        if (!Get.isRegistered<Mycoursesdetailscontroller>()) {
          Get.put<Mycoursesdetailscontroller>(
            Mycoursesdetailscontroller(courseId: selectedCourseId.value),
          );
        }
        return const Mycoursedetailsview();
      case PageType.mylesson:
        if (!Get.isRegistered<Mylessoncontroller>()) {
          final lesson = selectedLesson.value;

          if (lesson == null) {
            currentPage.value = PageType.mycoursedetails;
            return const Mycoursedetailsview();
          }

          Get.put<Mylessoncontroller>(Mylessoncontroller(lesson: lesson));
        }

        return const Mylessonview();
      case PageType.shippingpolicy:
        if (!Get.isRegistered<Shippingpolicycontroller>()) {
          Get.put(Shippingpolicycontroller());
        }
        return Shippingpolicyview();
      case PageType.returnandrefundpolicy:
        if (!Get.isRegistered<Returnandrefundcontroller>()) {
          Get.put(Returnandrefundcontroller());
        }
        return Returnandrefundview();
      case PageType.termsandservice:
        if (!Get.isRegistered<Termsandservicecontroller>()) {
          Get.put(Termsandservicecontroller());
        }
        return Termsandserviceview();
      case PageType.gallary:
        if (!Get.isRegistered<Gallarycontroller>()) {
          Get.put(Gallarycontroller());
        }
        return Gallaryview();
      case PageType.profiledetails:
        if (!Get.isRegistered<Profiledetailscontroller>()) {
          Get.put(Profiledetailscontroller());
        }
        return Profiledetailsview();
      case PageType.deleteaccount:
        if (!Get.isRegistered<Deleteaccountcontroller>()) {
          Get.put(Deleteaccountcontroller());
        }
        return Deleteaccountview();
      case PageType.blog:
        if (!Get.isRegistered<Blogcontroller>()) {
          Get.put(Blogcontroller());
        }
        return Blogview();
      case PageType.aboutus:
        if (!Get.isRegistered<Aboutuscontroller>()) {
          Get.put(Aboutuscontroller());
        }
        return Aboutusview();
      case PageType.profile:
      default:
        if (!Get.isRegistered<Profilecontroller>()) {
          Get.put(Profilecontroller());
        }

        return Profileview();
    }
  }

  Widget get currentWishlist {
    switch (currentPage.value) {
      case PageType.wishlist:
      default:
        return Wishlistview();
    }
  }

  Widget get currentHomePage {
    switch (currentPage.value) {
      case PageType.productdetails:
        if (!Get.isRegistered<Productdetailscontroller>()) {
          Get.put(Productdetailscontroller());
        }
        return Productdetailsview();
      case PageType.viewcart:
        if (!Get.isRegistered<Viewcartcontroller>()) {
          Get.put(Viewcartcontroller());
        }
        return Viewcart();
      case PageType.orderplace:
        if (!Get.isRegistered<Orderplacecontroller>()) {
          Get.put(Orderplacecontroller());
        }
        return Orderplaceview();
      case PageType.search:
        if (!Get.isRegistered<Searchdatacontroller>()) {
          Get.put(Searchdatacontroller());
        }
        return Searchview();
      case PageType.home:
      default:
        return Homeview();
    }
  }
}

class NavigationDebug {
  static final Stopwatch _watch = Stopwatch()..start();
  static void log(String message) {
    debugPrint('[NAV ${_watch.elapsedMilliseconds}ms] $message');
  }
}
