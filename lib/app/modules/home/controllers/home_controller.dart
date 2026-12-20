import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import '../../../data/enums.dart';
import '../../../data/sandbox_config.dart';
import '../../../engine/rule_modifier.dart';
import '../../../routes/app_pages.dart';
import '../../../services/database.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/views/login_dialog_view.dart';
import '../../../utils/utils.dart';
import 'intro_tale_controller.dart';
import 'tale_assets.dart';

class HomeController extends GetxController
    with GetSingleTickerProviderStateMixin, WidgetsBindingObserver {
  late FirebaseMessaging messaging;
  var isOnline = false.obs;
  var isLoading = true.obs;
  var shouldShowDialog = false.obs;
  final AuthController authController = Get.find<AuthController>();
  var withSound = false.obs;
  final player = AudioPlayer();
  late final AnimationController logoController =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..repeat();
  bool isVolumeZero = false;
  var firstTime = false.obs;
  var showTale = false.obs;
  var diff = difficult.normal.obs;
  var taleProgress = 0.0.obs;
  bool _homePrepared = false;

  /// True once every intro-tale image is precached (done in the background
  /// while the player is on Home, so the campaign prologue never shows blanks).
  final taleReady = false.obs;
  final Completer<void> _taleReadyCompleter = Completer<void>();

  /// Set while the prologue (intro tale) is playing as the campaign's entry:
  /// closing the tale then continues into the campaign map.
  bool openCampaignAfterTale = false;

  /// Campaign entry. The first time, plays the intro tale as the prologue
  /// (waiting on the loading curtain if the precache hasn't finished yet);
  /// afterwards goes straight to the campaign map.
  Future<void> openCampaign({bool replayPrologue = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(sharedPrefs.campaignPrologueSeen.name) ?? false;
    if (seen && !replayPrologue) {
      goToCampaign();
      return;
    }
    if (!taleReady.value) {
      isLoading.value = true;
      await _taleReadyCompleter.future;
      isLoading.value = false;
    }
    openCampaignAfterTale = true;
    Get.find<IntroTaleController>().showTale();
  }

  /// Called when the intro tale closes: continue into the campaign if the tale
  /// was opened as its prologue.
  Future<void> onTaleClosed() async {
    if (!openCampaignAfterTale) return;
    openCampaignAfterTale = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(sharedPrefs.campaignPrologueSeen.name, true);
    goToCampaign();
  }

  void goToCampaign() async {
    isLoading.value = true;
    await Future.delayed(const Duration(milliseconds: 500));
    await Get.toNamed(Routes.CAMPAIGN);
    // Back from the campaign: lift the curtain to reveal the menu again.
    isLoading.value = false;
  }

  void setMode(gameMode mode) async {
    isLoading.value = true;
    await Future.delayed(const Duration(milliseconds: 500));
    Get.toNamed(Routes.MATCH, arguments: mode);
    // isLoading.value = false;
  }

  /// Debug tool: launch a solo match with a single rule modifier active, to try
  /// a power/joker by hand. Gated behind `kDebugMode` in the UI.
  void startSandbox(RuleModifier modifier) async {
    isLoading.value = true;
    await Future.delayed(const Duration(milliseconds: 500));
    Get.toNamed(Routes.MATCH, arguments: SandboxConfig([modifier]));
  }

  Future<void> goToUrl(String url) async {
    final Uri _url = Uri.parse(url);
    if (!await launchUrl(_url)) {
      throw Exception('Could not launch $_url');
    }
  }

  void tryMultiplayer() {
    if (authController.user.value == null) {
      showAuthDialog();
    } else {
      setMode(gameMode.online);
    }
  }

  void playTitleSong() async {
    if (!withSound.value) {
      return;
    }
    stopTitleSong();
    await Future.delayed(const Duration(milliseconds: 800));
    player.play(AssetSource('sounds/titlescreen.mp3'));
    player.setReleaseMode(ReleaseMode.loop);
    resumeSong();
  }

  void setFirstTime(bool b) async {
    firstTime.value = b;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(sharedPrefs.firstTimeToOpen.name, b);
  }

  void setShowTale(bool b) async {
    showTale.value = b;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(sharedPrefs.showTale.name, b);
  }

  void setDifficult(difficult setDiff) async {
    diff.value = setDiff;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(sharedPrefs.difficult.name, setDiff.name);
  }

  void getDifficult() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    var localDiff = prefs.getString(sharedPrefs.difficult.name);
    if (localDiff == difficult.easy.name) {
      diff.value = difficult.easy;
    }
    if (localDiff == difficult.normal.name) {
      diff.value = difficult.normal;
    }
    if (localDiff == difficult.hard.name) {
      diff.value = difficult.hard;
    }
  }

  void playBattleSong() async {
    if (!withSound.value) {
      return;
    }
    stopTitleSong();
    await Future.delayed(const Duration(milliseconds: 800));
    player.play(AssetSource('sounds/battle.mp3'));
    player.setReleaseMode(ReleaseMode.loop);
    resumeSong();
  }

  void resumeSong() async {
    fadeSound(1, 0, player, 800);
    isVolumeZero = false;
  }

  void stopTitleSong() {
    if (!isVolumeZero) {
      fadeSound(0, 1, player, 800);
    }
    isVolumeZero = true;
  }

  void showAuthDialog() {
    Get.dialog(const LoginDialogView(), barrierDismissible: true);
  }

  void hideAuthDialog() {
    Get.back();
  }

  @override
  void onInit() async {
    print('Home Controller is ready');
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  toggleSound() {
    withSound.value = !withSound.value;
    if (withSound.value) {
      playTitleSong();
    } else {
      stopTitleSong();
    }
    final SharedPreferences prefs =
        SharedPreferences.getInstance() as SharedPreferences;
    prefs.setBool(sharedPrefs.withSound.name, withSound.value);
  }

  /// Lifts the loading curtain right away and precaches the intro-tale images
  /// in the background (the tale is now the campaign prologue, see
  /// [openCampaign]); progress shows only if the player waits on it.
  Future<void> prepareHome(BuildContext context) async {
    if (_homePrepared) return;
    _homePrepared = true;
    isLoading.value = false;
    int done = 0;
    for (final path in taleImagePaths) {
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {}
      done++;
      taleProgress.value = done / taleImagePaths.length;
    }
    taleReady.value = true;
    if (!_taleReadyCompleter.isCompleted) _taleReadyCompleter.complete();
  }

  @override
  void onReady() async {
    print('Home Controller is ready');
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    firstTime.value = prefs.getBool(sharedPrefs.firstTimeToOpen.name) ?? true;
    // The tale no longer auto-plays on first run: it's the campaign prologue.
    showTale.value = false;
    withSound.value = prefs.getBool(sharedPrefs.withSound.name) ?? false;

    getDifficult();

    isOnline.value = await isConnected();
    if (isOnline.value) {
      messaging = FirebaseMessaging.instance;
    }
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    // print('User granted permission: ${settings.authorizationStatus}');
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      String? token = await messaging.getToken(
        vapidKey:
            "BMnLhmaBDEW0nIVy5544WoLoHt4UFgCZsi2RBKGOSy_8dJbyW0UVXwxpXvWcpCfzPRStgLOHvALVu34ZDb6CcmM",
      );
      DatabaseController dbController = Get.find<DatabaseController>();
      if (kIsWeb) {
        dbController.recordToken(token);
      } else {
        messaging.subscribeToTopic("newMatches");
      }
    }

    if (authController.user.value == null) {
      authController.loading.value = true;
      await Future.delayed(const Duration(milliseconds: 1000));
      await authController.trySilentLogin();
      authController.loading.value = false;
    }

    // withSound.value = !kIsWeb;

    super.onReady();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      stopTitleSong();
    }
    if (state == AppLifecycleState.resumed && withSound.value) {
      resumeSong();
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
