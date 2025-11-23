import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:afn_test_admin/constants/constants.dart';
import 'package:afn_test_admin/controllers/dashboard_controller.dart';
import 'package:afn_test_admin/models/discussions_info_model.dart';
import 'discussion_info_detail.dart';

class Discussions extends StatelessWidget {
  const Discussions({Key? key}) : super(key: key);

  void _showUserDetails(BuildContext context, DiscussionInfoModel user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('User Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ${user.name ?? "N/A"}'),
            SizedBox(height: 8),
            Text('Joined: ${user.date ?? "N/A"}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();
    
    return Container(
      height: 540,
      padding: EdgeInsets.all(appPadding),
      decoration: BoxDecoration(
        color: secondaryColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Discussions',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              Text(
                'View All',
                style: TextStyle(
                  color: textColor.withOpacity(0.5),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          SizedBox(
            height: appPadding,
          ),
          Expanded(
            child: Obx(() {
              if (controller.discussions.isEmpty) {
                return Center(
                  child: Text(
                    'No users yet',
                    style: TextStyle(
                      color: textColor.withOpacity(0.5),
                    ),
                  ),
                );
              }
              
              return ListView.builder(
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: controller.discussions.length,
                itemBuilder: (context, index) => InkWell(
                  onTap: () {
                    // User detail dialog ya page open kar sakte hain
                    _showUserDetails(context, controller.discussions[index]);
                  },
                  child: DiscussionInfoDetail(
                    info: controller.discussions[index],
                  ),
                ),
              );
            }),
          )
        ],
      ),
    );
  }
}
