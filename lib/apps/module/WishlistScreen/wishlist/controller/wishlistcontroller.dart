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
  final RxList<Map<String, dynamic>> wishlists = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> wishlistProducts =
      <Map<String, dynamic>>[].obs;
  final RxString activeWishlistId = ''.obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  StreamSubscription<User?>? _authSubscription;
  String? _currentUid;
  CollectionReference<Map<String, dynamic>> get _wishlistCollection {
    final uid = _currentUid;
    if (uid == null || uid.isEmpty) {
      throw Exception('Customer is not authenticated with Firebase.');
    }
    return _firestore.collection('users').doc(uid).collection('wishlists');
  }

  String get _activeKey => 'malia_active_wishlist_${_currentUid ?? "guest"}';
  @override
  void onInit() {
    super.onInit();
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user == null) {
        _currentUid = null;
        wishlists.clear();
        wishlistProducts.clear();
        activeWishlistId.value = '';
        isLoading.value = false;
      } else {
        _currentUid = user.uid;
        loadWishlists();
      }
    });
    final user = _auth.currentUser;
    if (user != null) {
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

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _wishlistSubscription;
  Future<void> loadWishlists() async {
    final user = _auth.currentUser;
    if (user == null) {
      wishlists.clear();
      wishlistProducts.clear();
      activeWishlistId.value = '';
      return;
    }
    if (_currentUid == user.uid && _wishlistSubscription != null) {
      return;
    }
    _currentUid = user.uid;
    await _wishlistSubscription?.cancel();
    _wishlistSubscription = null;
    isLoading.value = true;
    _wishlistSubscription = _wishlistCollection.snapshots().listen(
      (snapshot) async {
        if (_auth.currentUser?.uid != user.uid) return;
        final loadedWishlists = snapshot.docs.map((doc) {
          return {'id': doc.id, ...doc.data()};
        }).toList();
        wishlists.assignAll(loadedWishlists);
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
        if (!activeExists) {
          activeWishlistId.value = wishlists.first['id'].toString();
        }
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

  Future<void> createWishlist(String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;
    if (_auth.currentUser == null) {
      AppSnackbar.error('Please sign in to save your wishlist.');
      return;
    }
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
      AppSnackbar.error('Unable to create wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  void selectWishlist(String id) {
    if (activeWishlistId.value == id) return;
    final exists = wishlists.any((wishlist) => wishlist['id'].toString() == id);
    if (!exists) return;
    activeWishlistId.value = id;
    _loadActiveProducts();
    _storage.write(_activeKey, id);
  }

  Future<void> addProductToWishlist(
    String wishlistId,
    Map<String, dynamic> product,
  ) async {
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
    if (products.any((item) => item['id']?.toString() == productId)) {
      AppSnackbar.error('This product is already in this wishlist.');
      return;
    }
    products.add(Map<String, dynamic>.from(product));
    try {
      isSyncing.value = true;
      await _wishlistCollection.doc(wishlistId).update({
        'products': products,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      wishlists[index]['products'] = products;
      if (activeWishlistId.value == wishlistId) {
        wishlistProducts.assignAll(products);
      }
      wishlists.refresh();
    } catch (e) {
      AppSnackbar.error('Unable to add product to wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> addToWishlist(Map<String, dynamic> product) async {
    final productId = product['id']?.toString();
    if (productId == null || productId.isEmpty) {
      AppSnackbar.error('Product ID is missing.');
      return;
    }
    if (isWishlisted(productId)) return;
    if (activeWishlistId.value.isEmpty) {
      AppSnackbar.error('Please select a wishlist first.');
      return;
    }
    final products = [
      ...wishlistProducts.map((item) => Map<String, dynamic>.from(item)),
      Map<String, dynamic>.from(product),
    ];
    try {
      isSyncing.value = true;
      await _wishlistCollection.doc(activeWishlistId.value).update({
        'products': products,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      wishlistProducts.assignAll(products);
      final index = wishlists.indexWhere(
        (item) => item['id'].toString() == activeWishlistId.value,
      );
      if (index != -1) {
        wishlists[index]['products'] = products;
        wishlists.refresh();
      }
    } catch (e) {
      AppSnackbar.error('Unable to add product to wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> removeFromWishlist(String productId) async {
    final updatedProducts = wishlistProducts
        .where((item) => item['id']?.toString() != productId)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    try {
      isSyncing.value = true;
      await _wishlistCollection.doc(activeWishlistId.value).update({
        'products': updatedProducts,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      wishlistProducts.assignAll(updatedProducts);
      final index = wishlists.indexWhere(
        (item) => item['id'].toString() == activeWishlistId.value,
      );
      if (index != -1) {
        wishlists[index]['products'] = updatedProducts;
        wishlists.refresh();
      }
    } catch (e) {
      AppSnackbar.error('Unable to remove product from wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> deleteWishlist(String id) async {
    if (wishlists.length <= 1) {
      AppSnackbar.error('Keep at least one wishlist.');
      return;
    }
    try {
      isSyncing.value = true;
      await _wishlistCollection.doc(id).delete();
      wishlists.removeWhere((item) => item['id'].toString() == id);
      if (activeWishlistId.value == id) {
        activeWishlistId.value = wishlists.first['id'].toString();
        _loadActiveProducts();
        _storage.write(_activeKey, activeWishlistId.value);
      }
      wishlists.refresh();
    } catch (e) {
      AppSnackbar.error('Unable to delete wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> renameWishlist(String id, String newName) async {
    final cleanName = newName.trim();
    if (cleanName.isEmpty) return;
    final index = wishlists.indexWhere((item) => item['id'].toString() == id);
    if (index == -1) return;
    try {
      isSyncing.value = true;
      await _wishlistCollection.doc(id).update({
        'name': cleanName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      wishlists[index]['name'] = cleanName;
      wishlists.refresh();
    } catch (e) {
      AppSnackbar.error('Unable to rename wishlist.');
    } finally {
      isSyncing.value = false;
    }
  }

  bool isWishlisted(String productId) {
    return wishlistProducts.any((item) => item['id']?.toString() == productId);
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

  Future<void> toggleWishlist(Map<String, dynamic> product) async {
    final productId = product['id']?.toString();
    if (productId == null || productId.isEmpty) return;
    if (isWishlisted(productId)) {
      await removeFromWishlist(productId);
    } else {
      await addToWishlist(product);
    }
  }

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
        message.writeln('   https://maliaextensions.com/products/$handle');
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
