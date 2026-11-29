import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:fasta_deliveries/api/api_client.dart';
import 'package:fasta_deliveries/features/auth/screens/sign_up_screen.dart';
import 'package:fasta_deliveries/features/splash/controllers/splash_controller.dart';
import 'package:fasta_deliveries/helper/auth_helper.dart';
import 'package:fasta_deliveries/helper/route_helper.dart';
import 'package:fasta_deliveries/util/app_constants.dart';

class LinkConverter{

  static String? convertDeepLink(Uri? uri){
    String? link;
    if(uri != null) {
      if (kDebugMode) {
        print('Received Deep Link URI: $uri');
      }

      String host = uri.host;
      if(host.isNotEmpty && AppConstants.webHostedUrl.contains(host)) {
        link = uri.path;
        if(uri.queryParameters.isNotEmpty) {
          link += '?';
          uri.queryParameters.forEach((key, value) {
            link = '$link$key=$value&';
          });
          link = link!.substring(0, link!.length - 1);
        }
      }
    }
    if (kDebugMode) {
      print('Converted Deep Link path: $link');
    }

    ///home page: https://ammart-8bc78.web.app/?module=food&from-splash=false
    ///product details: https://ammart-8bc78.web.app/item-details/capsule-and-tablet-icon-illustration?id=403&page=item&module=grocery
    ///

    Get.find<SplashController>().setDeeplink(uri);

    navigateFromLink(link, uri: uri);
    return link;
  }

  static Future<void> navigateFromLink(String? link, {Uri? uri}) async {
    print('====navigating from link: $link');
    if(link != null) {
      print('====linked route config: ${Get.find<SplashController>().configModel}');
      if(Get.find<SplashController>().configModel == null) {
        print('======config data call from link converter helper');
       await Get.find<SplashController>().getConfigData(notificationBody: null, canRoute: false);
      }

      if(link.startsWith('/?module=')) {
        if (kDebugMode) {
          print('=======Navigating to initial route: $link');
        }
        String moduleId = uri?.queryParameters['module'] ?? '';
        Future.delayed(const Duration(milliseconds: 500), () {
          Get.toNamed(RouteHelper.getInitialRoute(moduleId: moduleId, fromDeeplink: true));
        });
      } else if(link.startsWith(RouteHelper.store) && !GetPlatform.isWeb) {
        if (kDebugMode) {
          print('=======Navigating to store_new route: $link');
          ///store_new details: https://ammart-8bc78.web.app/store/hungry-puppets46?id=46&page=store&module=food
        }
        int storeID = int.tryParse(uri!.queryParameters['id'] ?? '') ?? 0;
        String moduleId = uri.queryParameters['module'] ?? '';
        String page = uri.queryParameters['page'] ?? '';
        String slug = link.split('/').last;
        Future.delayed(const Duration(milliseconds: 500), () {
          print('======store_new route parameters: storeID: $storeID, moduleId: $moduleId, page: $page, slug: $slug');
          Get.toNamed(RouteHelper.getStoreRoute(id: storeID, page: page, slug: slug, moduleId: moduleId, fromDeeplink: true));
        });
      } else if(link.startsWith('/product/') && !GetPlatform.isWeb) {
        // Website product pages: https://web.fastadeliveries.co.ke/product/{slug or id}.
        // The details API accepts either, so resolve the numeric id the app screen needs.
        String key = Uri.decodeComponent(uri!.pathSegments.length > 1 ? uri.pathSegments[1] : '');
        String moduleId = uri.queryParameters['module'] ?? '';
        int itemID = int.tryParse(key) ?? 0;
        String slug = itemID > 0 ? '' : key;
        if(itemID == 0 && key.isNotEmpty) {
          Response response = await Get.find<ApiClient>().getData('${AppConstants.itemDetailsUri}${Uri.encodeComponent(key)}', handleError: false);
          if(response.statusCode == 200 && response.body is Map && response.body['id'] != null) {
            itemID = int.tryParse(response.body['id'].toString()) ?? 0;
            moduleId = moduleId.isNotEmpty ? moduleId : (response.body['module_id']?.toString() ?? '');
          }
        }
        Future.delayed(const Duration(milliseconds: 500), () {
          if(itemID > 0) {
            Get.toNamed(RouteHelper.getItemDetailsRoute(itemID, false, slug, slug: slug, moduleId: moduleId, fromDeeplink: true));
          } else {
            Get.offAllNamed(RouteHelper.getInitialRoute());
          }
        });
      } else if(link.startsWith(RouteHelper.itemDetails) && !GetPlatform.isWeb) {
        if (kDebugMode) {
          print('=======Navigating to item details route: $link');
        }
        int itemID = int.tryParse(uri!.queryParameters['id'] ?? '') ?? 0;
        String moduleId = uri.queryParameters['module'] ?? '';
        String slug = link.split('/').last;
        Future.delayed(const Duration(milliseconds: 500), () {
          Get.toNamed(RouteHelper.getItemDetailsRoute(itemID, false, slug, slug: slug, moduleId: moduleId, fromDeeplink: true));
        });
      } else if(link.startsWith(RouteHelper.referAndEarn) && !GetPlatform.isWeb) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if(AuthHelper.isLoggedIn()) {
            Get.toNamed(RouteHelper.getReferAndEarnRoute());
          } else {
            String? referCode = uri!.queryParameters['code'];
            Get.to(()=> SignUpScreen(exitFromApp: false, referCode: referCode));
          }
        });
      } else {
        if (kDebugMode) {
          print('=======Unknown deep link route: $link');
        }
        Future.delayed(const Duration(milliseconds: 500), () {
          Get.offAllNamed(RouteHelper.getInitialRoute());
        });
      }
    }
  }

}

