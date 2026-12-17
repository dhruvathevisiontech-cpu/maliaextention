
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:share_plus/share_plus.dart';

class Wishlistcontroller extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GetStorage _storage = GetStorage();

  final RxList<Map<String, dynamic>> wishlists =
      <Map<String, dynamic>>[].obs;

  final RxList<Map<String, dynamic>> wishlistProducts =
      <Map<String, dynamic>>[].obs;

  final RxString activeWishlistId = ''.obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;

  StreamSubscription<User?>? _authSubscription;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _wishlistSubscription;

  String? _currentUid;

  static const String _guestWishlistsKey = 'malia_guest_wishlists';
  void _log(String message) {
    debugPrint('❤️ [WISHLIST] $message');
  }
  bool get isGuest => _auth.currentUser == null;

  CollectionReference<Map<String, dynamic>> get _wishlistCollection {
    final uid = _currentUid;

    if (uid == null || uid.isEmpty) {
      throw Exception('Customer is not authenticated with Firebase.');
    }

    return _firestore.collection('users').doc(uid).collection('wishlists');
  }

  String get _activeKey =>
      'malia_active_wishlist_${_currentUid ?? "guest"}';

  @override
  void onInit() {
    super.onInit();
    _log('Controller initialized');
    _log('Current user: ${_auth.currentUser?.uid ?? "GUEST"}');
    _log('Guest mode: $isGuest');
    _authSubscription = _auth.authStateChanges().listen((user) {
      _log('Auth state changed: ${user?.uid ?? "GUEST"}');
      if (user == null) {
        _currentUid = null;
        loadWishlists();
      } else {
        _currentUid = user.uid;
        loadWishlists();
      }
    });

    // Load the correct wishlist immediately.
    final user = _auth.currentUser;

    if (user == null) {
      loadWishlists();
    } else {
      _currentUid = user.uid;
      loadWishlists();
    }
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    _wishlistSubscription?.cancel();
    super.onClose();
  }

  // --------------------------------------------------
  // GUEST WISHLIST - LOCAL STORAGE
  // --------------------------------------------------

  void _saveGuestWishlists() {

    final data = wishlists.map((wishlist) {
      return Map<String, dynamic>.from(wishlist);
    }).toList();
    _log('Saving guest wishlists...');
    _log('Wishlist count: ${data.length}');
    _log('Active wishlist: ${activeWishlistId.value}');
    _log('Total products: ${data.fold<int>(
      0,
          (total, item) => total + ((item['products'] as List?)?.length ?? 0),
    )}');
    _storage.write(_guestWishlistsKey, data);
    _storage.write(_activeKey, activeWishlistId.value);
    _log('Guest wishlist data saved successfully');
  }

  void _loadGuestWishlists() {
    _log('Loading guest wishlists from GetStorage');
    final savedData = _storage.read(_guestWishlistsKey);
    _log('Stored data exists: ${savedData != null}');
    final loaded = <Map<String, dynamic>>[];
    _log('Loaded guest wishlist count: ${loaded.length}');
    if (savedData is List) {
      for (final item in savedData) {
        if (item is Map) {
          loaded.add(Map<String, dynamic>.from(item));
        }
      }
    }
    _log('Active guest wishlist: ${activeWishlistId.value}');
    _log('Active wishlist products: ${wishlistProducts.length}');
    // Create a default wishlist for a new guest.
    if (loaded.isEmpty) {
      loaded.add({
        'id': 'guest_default',
        'name': 'My Wishlist',
        'products': <Map<String, dynamic>>[],
      });
    }

    wishlists.assignAll(loaded);

    final savedActiveId = _storage.read<String>(_activeKey);

    final activeExists = wishlists.any(
          (item) => item['id']?.toString() == savedActiveId,
    );

    activeWishlistId.value = activeExists
        ? savedActiveId!
        : wishlists.first['id'].toString();

    _loadActiveProducts();
    _saveGuestWishlists();

    isLoading.value = false;
  }

  // --------------------------------------------------
  // LOAD WISHLISTS
  // --------------------------------------------------

  Future<void> loadWishlists() async {
    _log('loadWishlists() called');
    _log('Current mode: ${isGuest ? "GUEST" : "LOGGED IN"}');
    final user = _auth.currentUser;

    // Guest user: use local storage.
    if (user == null) {
      _currentUid = null;

      await _wishlistSubscription?.cancel();
      _wishlistSubscription = null;
      _log('Loading local guest wishlist');
      _loadGuestWishlists();
      return;
    }

    // Logged-in user: use Firestore.
    if (_currentUid == user.uid && _wishlistSubscription != null) {
      return;
    }
    _log('Loading Firestore wishlist for UID: ${user.uid}');
    _currentUid = user.uid;

    await _wishlistSubscription?.cancel();
    _wishlistSubscription = null;

    isLoading.value = true;

    _wishlistSubscription = _wishlistCollection.snapshots().listen(
          (snapshot) async {
        if (_auth.currentUser?.uid != user.uid) return;

        final loadedWishlists = snapshot.docs.map((doc) {
          return {
            'id': doc.id,
            ...doc.data(),
          };
        }).toList();

        wishlists.assignAll(loadedWishlists);
        _log('Firestore wishlist count: ${loadedWishlists.length}');
        _log('Firestore wishlist snapshot received');
        if (wishlists.isEmpty) {
          if (!isSyncing.value) {
            await createWishlist('My Wishlist');
          }
          return;
        }

        final savedActiveId = _storage.read<String>(_activeKey);

        final activeExists = wishlists.any(
              (item) => item['id'].toString() == savedActiveId,
        );

        activeWishlistId.value = activeExists
            ? savedActiveId!
            : wishlists.first['id'].toString();

        _loadActiveProducts();

        _storage.write(_activeKey, activeWishlistId.value);

        isLoading.value = false;
      },
      onError: (error) {
        debugPrint('Wishlist Firestore Error: $error');
        isLoading.value = false;
        AppSnackbar.error('Unable to sync your wishlists.');
      },
    );
  }

  // --------------------------------------------------
  // ACTIVE WISHLIST
  // --------------------------------------------------

  Map<String, dynamic>? get activeWishlist {
    for (final wishlist in wishlists) {
      if (wishlist['id'].toString() == activeWishlistId.value) {
        return wishlist;
      }
    }

    return null;
  }

  void _loadActiveProducts() {
    final wishlist = activeWishlist;
    final savedProducts = wishlist?['products'];

    wishlistProducts.assignAll(
      savedProducts is List
          ? savedProducts
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
          : <Map<String, dynamic>>[],
    );
  }

  // --------------------------------------------------
  // CREATE WISHLIST
  // --------------------------------------------------

  Future<void> createWishlist(String name) async {
    final cleanName = name.trim();

    if (cleanName.isEmpty) return;

    // Guest: create a local wishlist.
    if (isGuest) {
      final id = 'guest_${DateTime.now().microsecondsSinceEpoch}';

      final newWishlist = {
        'id': id,
        'name': cleanName,
        'products': <Map<String, dynamic>>[],
      };

      wishlists.add(newWishlist);

      activeWishlistId.value = id;
      wishlistProducts.clear();

      _saveGuestWishlists();
      wishlists.refresh();

      return;
    }

    // Logged-in: create a Firestore wishlist.
    try {
      isSyncing.value = true;

      final docRef = _wishlistCollection.doc();

      final wishlistData = {
        'name': cleanName,
        'products': <Map<String, dynamic>>[],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await docRef.set(wishlistData);

      final newWishlist = {
        'id': docRef.id,
        'name': cleanName,
        'products': <Map<String, dynamic>>[],
      };

      wishlists.add(newWishlist);

      activeWishlistId.value = docRef.id;
      wishlistProducts.clear();

      _storage.write(_activeKey, docRef.id);
      wishlists.refresh();
    } catch (e) {
      debugPrint('Create wishlist error: $e');
      AppSnackbar.error('Unable to create wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  // --------------------------------------------------
  // SELECT WISHLIST
  // --------------------------------------------------

  void selectWishlist(String id) {
    if (activeWishlistId.value == id) return;

    final exists = wishlists.any(
          (wishlist) => wishlist['id'].toString() == id,
    );

    if (!exists) return;

    activeWishlistId.value = id;

    _loadActiveProducts();

    if (isGuest) {
      _saveGuestWishlists();
    } else {
      _storage.write(_activeKey, id);
    }
  }

  // --------------------------------------------------
  // ADD PRODUCT TO SELECTED WISHLIST
  // --------------------------------------------------

  Future<void> addProductToWishlist(
      String wishlistId,
      Map<String, dynamic> product,
      ) async {
    _log('Add product requested');
    _log('Wishlist ID: $wishlistId');
    _log('Product ID: ${product['id']}');
    _log('Mode: ${isGuest ? "GUEST" : "LOGGED IN"}');
    final productId = product['id']?.toString() ?? '';

    if (productId.isEmpty) {
      AppSnackbar.error('Product ID is missing.');
      return;
    }

    final index = wishlists.indexWhere(
          (item) => item['id'].toString() == wishlistId,
    );

    if (index == -1) return;

    final rawProducts = wishlists[index]['products'];

    final products = rawProducts is List
        ? rawProducts
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList()
        : <Map<String, dynamic>>[];

    if (products.any(
          (item) => item['id']?.toString() == productId,
    )) {
      AppSnackbar.error('This product is already in this wishlist.');
      return;
    }

    products.add(Map<String, dynamic>.from(product));
    _log('Product is not already in this wishlist');
    _log('Products before adding: ${products.length}');
    // Guest: save locally.
    if (isGuest) {
      wishlists[index]['products'] = products;

      if (activeWishlistId.value == wishlistId) {
        wishlistProducts.assignAll(products);
      }

      _saveGuestWishlists();
      _log('Guest product added successfully');
      _log('Products after adding: ${products.length}');
      wishlists.refresh();

      return;
    }

    // Logged-in: save to Firestore.
    try {
      isSyncing.value = true;

      await _wishlistCollection.doc(wishlistId).update({
        'products': products,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _log('Firestore product update successful');
      wishlists[index]['products'] = products;

      if (activeWishlistId.value == wishlistId) {
        wishlistProducts.assignAll(products);
      }

      wishlists.refresh();
    } catch (e) {
      _log('ERROR adding product: $e');
      AppSnackbar.error('Unable to add product to wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  // --------------------------------------------------
  // ADD TO ACTIVE WISHLIST
  // --------------------------------------------------

  Future<void> addToWishlist(Map<String, dynamic> product) async {
    final productId = product['id']?.toString();

    if (productId == null || productId.isEmpty) {
      AppSnackbar.error('Product ID is missing.');
      return;
    }

    if (isProductInAnyWishlist(productId)) return;

    if (activeWishlistId.value.isEmpty) {
      AppSnackbar.error('Please select a wishlist first.');
      return;
    }

    await addProductToWishlist(
      activeWishlistId.value,
      product,
    );
  }

  // --------------------------------------------------
  // REMOVE PRODUCT
  // --------------------------------------------------

  Future<void> removeFromWishlist(String productId) async {
    _log('Remove product requested: $productId');
    _log('Active wishlist: ${activeWishlistId.value}');
    _log('Mode: ${isGuest ? "GUEST" : "LOGGED IN"}');
    _log('Products before removal: ${wishlistProducts.length}');
    if (activeWishlistId.value.isEmpty) return;

    final updatedProducts = wishlistProducts
        .where((item) => item['id']?.toString() != productId)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final index = wishlists.indexWhere(
          (item) => item['id'].toString() == activeWishlistId.value,
    );

    if (index == -1) return;

    // Guest: update local storage.
    if (isGuest) {
      wishlists[index]['products'] = updatedProducts;
      wishlistProducts.assignAll(updatedProducts);

      _saveGuestWishlists();
      _log('Guest product removed successfully');
      _log('Products remaining: ${wishlistProducts.length}');
      wishlists.refresh();
      _log('Firestore product removal successful');
      _log('Products remaining: ${wishlistProducts.length}');
      return;
    }

    // Logged-in: update Firestore.
    try {
      isSyncing.value = true;

      await _wishlistCollection.doc(activeWishlistId.value).update({
        'products': updatedProducts,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      wishlistProducts.assignAll(updatedProducts);

      wishlists[index]['products'] = updatedProducts;
      wishlists.refresh();
    } catch (e) {
      debugPrint('Remove product error: $e');
      AppSnackbar.error('Unable to remove product from wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  // --------------------------------------------------
  // DELETE WISHLIST
  // --------------------------------------------------

  Future<void> deleteWishlist(String id) async {
    if (wishlists.length <= 1) {
      AppSnackbar.error('Keep at least one wishlist.');
      return;
    }

    try {
      isSyncing.value = true;

      if (isGuest) {
        wishlists.removeWhere(
              (item) => item['id'].toString() == id,
        );

        if (activeWishlistId.value == id) {
          activeWishlistId.value = wishlists.first['id'].toString();
          _loadActiveProducts();
        }

        _saveGuestWishlists();
        wishlists.refresh();

        return;
      }

      await _wishlistCollection.doc(id).delete();

      wishlists.removeWhere(
            (item) => item['id'].toString() == id,
      );

      if (activeWishlistId.value == id) {
        activeWishlistId.value = wishlists.first['id'].toString();
        _loadActiveProducts();
        _storage.write(_activeKey, activeWishlistId.value);
      }

      wishlists.refresh();
    } catch (e) {
      debugPrint('Delete wishlist error: $e');
      AppSnackbar.error('Unable to delete wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  // --------------------------------------------------
  // RENAME WISHLIST
  // --------------------------------------------------

  Future<void> renameWishlist(String id, String newName) async {
    final cleanName = newName.trim();

    if (cleanName.isEmpty) return;

    final index = wishlists.indexWhere(
          (item) => item['id'].toString() == id,
    );

    if (index == -1) return;

    try {
      isSyncing.value = true;

      if (isGuest) {
        wishlists[index]['name'] = cleanName;

        _saveGuestWishlists();
        wishlists.refresh();

        return;
      }

      await _wishlistCollection.doc(id).update({
        'name': cleanName,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      wishlists[index]['name'] = cleanName;
      wishlists.refresh();
    } catch (e) {
      debugPrint('Rename wishlist error: $e');
      AppSnackbar.error('Unable to rename wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  // --------------------------------------------------
  // WISHLIST CHECKS
  // --------------------------------------------------

  bool isWishlisted(String productId) {
    return wishlistProducts.any(
          (item) => item['id']?.toString() == productId,
    );
  }

  bool isProductInWishlist(String wishlistId, String productId) {
    final index = wishlists.indexWhere(
          (item) => item['id'].toString() == wishlistId,
    );

    if (index == -1) return false;

    final products = wishlists[index]['products'];

    return products is List &&
        products.whereType<Map>().any(
              (item) => item['id']?.toString() == productId,
        );
  }

  bool isProductInAnyWishlist(String productId) {
    return wishlists.any((wishlist) {
      final products = wishlist['products'];

      return products is List &&
          products.whereType<Map>().any(
                (item) => item['id']?.toString() == productId,
          );
    });
  }

  // --------------------------------------------------
  // TOGGLE WISHLIST
  // --------------------------------------------------

  Future<void> toggleWishlist(Map<String, dynamic> product) async {
    final productId = product['id']?.toString();

    _log('Toggle wishlist called');
    _log('Product ID: $productId');
    _log('Currently wishlisted: ${productId != null && isWishlisted(productId)}');

    if (productId == null || productId.isEmpty) {
      _log('ERROR: Product ID is missing');
      return;
    }

    if (isWishlisted(productId)) {
      _log('Product already wishlisted. Removing...');
      await removeFromWishlist(productId);
    } else {
      _log('Product not wishlisted. Adding...');
      await addToWishlist(product);
    }

    _log('Toggle completed');
    _log('Current active wishlist products: ${wishlistProducts.length}');
  }

  // --------------------------------------------------
  // SHARE WISHLIST
  // --------------------------------------------------

  Future<void> shareWishlist() async {
    final wishlist = activeWishlist;

    if (wishlist == null) {
      AppSnackbar.error('Please select a wishlist first.');
      return;
    }

    final wishlistName = wishlist['name']?.toString() ?? 'My Wishlist';
    final savedProducts = wishlist['products'] as List? ?? [];

    if (savedProducts.isEmpty) {
      AppSnackbar.error('Add some products before sharing this wishlist.');
      return;
    }

    final message = StringBuffer();

    message.writeln('My Malia Extensions Wishlist');
    message.writeln(wishlistName);
    message.writeln('');
    message.writeln('Here are my ${savedProducts.length} favorite products:');
    message.writeln('');

    for (var i = 0; i < savedProducts.length; i++) {
      final item = savedProducts[i];

      if (item is! Map) continue;

      final name = item['name']?.toString() ?? 'Product';
      final variant = item['variant']?.toString() ?? '';
      final price = item['price']?.toString() ?? '';
      final handle = item['handle']?.toString() ?? '';

      message.writeln('${i + 1}. $name');

      if (variant.isNotEmpty) {
        message.writeln('   Variant: $variant');
      }

      if (price.isNotEmpty) {
        message.writeln('   Price: $price');
      }

      if (handle.isNotEmpty) {
        message.writeln(
          '   https://maliaextensions.com/products/$handle',
        );
      }

      message.writeln('');
    }

    message.writeln('Explore more at https://maliaextensions.com');

    await SharePlus.instance.share(
      ShareParams(
        text: message.toString(),
        subject: '$wishlistName - Malia Extensions',
      ),
    );
  }
}
