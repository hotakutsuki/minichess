import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/gameObjects/BackgroundController.dart';
import '../../language/controllers/language_controller.dart';
import '../controllers/campaign_controller.dart';

/// Campaign map. Placeholder until the map PR lands.
class CampaignView extends GetView<CampaignController> {
  const CampaignView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final l = Get.find<LanguageController>();
    return Scaffold(
      body: SafeArea(
        child: Stack(alignment: Alignment.center, children: [
          Get.find<BackgroundController>().backGround(context),
          Text(l.g('Campaign'),
              style: const TextStyle(fontSize: 32, color: Colors.white70)),
          Positioned(
            top: 10,
            left: 10,
            child: FloatingActionButton(
              heroTag: 'campaignBack',
              mini: true,
              onPressed: Get.back,
              child: const Icon(Icons.arrow_back),
            ),
          ),
        ]),
      ),
    );
  }
}
