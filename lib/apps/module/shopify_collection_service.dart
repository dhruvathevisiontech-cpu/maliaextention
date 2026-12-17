import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get_utils/src/get_utils/get_utils.dart';
import 'package:http/http.dart' as http;

class ShopifyCollectionService {
  //Main Store
  static const String storeDomain = '7b4ae8-00.myshopify.com';
  static const String apiVersion = '2026-10';
  static const String storefrontToken = '0e45c3196b3670a3eea75b07ba09e0e7';
  static String get baseUrl =>
      'https://$storeDomain/api/$apiVersion/graphql.json';

  static Future<Map<String, dynamic>> query(
    String query, {
    Map<String, dynamic> variables = const {},
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        'X-Shopify-Storefront-Access-Token': storefrontToken,
      },
      body: jsonEncode({'query': query, 'variables': variables}),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Shopify API failed: ${response.statusCode} ${response.body}',
      );
    }
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    if (result['errors'] != null) {
      throw Exception('Shopify GraphQL errors: ${result['errors']}');
    }
    return result['data'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>?> getWebinarsPage() async {
    const query = r'''
    query GetWebinarsPage {
      page(handle: "webinars") {
        id
        title
        handle
        body
        updatedAt
      }
    }
  ''';

    final data = await queryTokenless(query);
    final page = data['page'];

    if (page is! Map<String, dynamic>) {
      return null;
    }

    return page;
  }

  static Future<Map<String, dynamic>?> getWebinarDetailsPage(
      String registrationUrl,
      ) async {
    final uri = Uri.parse('https://maliaextensions.com')
        .resolve(registrationUrl);

    final segments = uri.pathSegments;

    if (segments.length < 2 ||
        segments[0] != 'pages' ||
        segments[1].isEmpty) {
      throw Exception('Invalid webinar registration URL.');
    }

    final handle = segments[1];

    const query = r'''
    query GetWebinarDetailsPage($handle: String!) {
      page(handle: $handle) {
        id
        title
        handle
        body
        updatedAt
      }
    }
  ''';

    final data = await queryTokenless(
      query,
      variables: {
        'handle': handle,
      },
    );

    final page = data['page'];

    if (page is! Map<String, dynamic>) {
      return null;
    }

    return page;
  }


  static Future<List<Map<String, dynamic>>> getOnlineEducationCourses() async {
    const String query = r'''
    query GetOnlineEducationCourses($handle: String!) {
      collection(handle: $handle) {
        id
        title
        handle
        products(first: 50) {
          edges {
            node {
              id
              title
              handle
              description
              descriptionHtml
              availableForSale
              onlineStoreUrl

              featuredImage {
                url
                altText
              }

              onlineTrainingCourse: metafield(
                namespace: "custom"
                key: "online_training_courses"
              ) {
                type
                value
                reference {
                  ... on Metaobject {
                    id
                    handle
                    type
                    fields {
                      key
                      value
                      reference {
                        ... on MediaImage {
                          image {
                            url
                            altText
                          }
                        }
                      }
                    }
                  }
                }
              }

              priceRange {
                minVariantPrice {
                  amount
                  currencyCode
                }
              }
            }
          }
        }
      }
    }
  ''';

    final data = await ShopifyCollectionService.query(
      query,
      variables: {
        'handle': 'online-education',
      },
    );

    final collection = data['collection'];

    if (collection is! Map<String, dynamic>) {
      return [];
    }

    final products = collection['products'];

    if (products is! Map<String, dynamic>) {
      return [];
    }

    final edges = products['edges'];

    if (edges is! List) {
      return [];
    }

    return edges
        .whereType<Map<String, dynamic>>()
        .map((edge) => edge['node'])
        .whereType<Map<String, dynamic>>()
        .toList();
  }


  static Future<Map<String, dynamic>> queryTokenless(
    String query, {
    Map<String, dynamic> variables = const {},
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'query': query, 'variables': variables}),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Shopify API failed: ${response.statusCode} ${response.body}',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid Shopify GraphQL response.');
    }
    if (decoded['errors'] != null) {
      throw Exception('Shopify GraphQL errors: ${decoded['errors']}');
    }
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw Exception('Shopify returned no GraphQL data.');
    }
    return data;
  }


  static Future<void> sendPasswordResetEmail(String email) async {
    const mutation = r'''
    mutation CustomerRecover($email: String!) {
      customerRecover(email: $email) {
        customerUserErrors {
          field
          message
          code
        }
      }
    }
  ''';

    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty || !GetUtils.isEmail(normalizedEmail)) {
      throw Exception('Please enter a valid email address.');
    }

    log('[FORGOT PASSWORD] Sending Shopify password reset request.');

    final data = await ShopifyCollectionService.query(
      mutation,
      variables: {'email': normalizedEmail},
    );

    final result = data['customerRecover'];

    if (result is! Map<String, dynamic>) {
      throw Exception('Shopify did not return a valid response.');
    }

    final errors = result['customerUserErrors'] as List? ?? [];

    if (errors.isNotEmpty) {
      for (final error in errors) {
        log(
          '[FORGOT PASSWORD] Shopify error: '
              '${error['code']} - ${error['message']}',
        );
      }

      throw Exception(
        errors.map((e) => e['message']).join(', '),
      );
    }

    log('[FORGOT PASSWORD] Shopify accepted the request.');
  }


  static Future<List<String>> getGalleryImages() async {
    const String query = r'''
    query GetGallery {
      metaobjects(type: "gallery", first: 10) {
        nodes {
          id
          handle

          galleryImages: field(key: "gallery_images") {
            references(first: 50) {
              nodes {
                ... on MediaImage {
                  image {
                    url
                  }
                }
              }
            }
          }
        }
      }
    }
  ''';
    final response = await http.post(
      Uri.parse('https://$storeDomain/api/$apiVersion/graphql.json'),
      headers: {
        'Content-Type': 'application/json',
        'X-Shopify-Storefront-Access-Token': storefrontToken,
      },
      body: jsonEncode({'query': query}),
    );
    if (response.statusCode != 200) {
      throw Exception('Gallery API error: ${response.statusCode}');
    }
    final Map<String, dynamic> responseData = jsonDecode(response.body);
    if (responseData['errors'] != null) {
      throw Exception(responseData['errors']);
    }
    final List<dynamic> galleries =
        responseData['data']['metaobjects']['nodes'];
    if (galleries.isEmpty) {
      return [];
    }
    final List<dynamic> imageNodes =
        galleries.first['galleryImages']?['references']?['nodes'] ?? [];
    return imageNodes
        .map<String?>((item) => item['image']?['url'] as String?)
        .whereType<String>()
        .toList();
  }
}