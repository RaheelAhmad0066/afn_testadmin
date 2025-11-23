import 'package:flutter/material.dart';
import 'package:afn_test_admin/constants/constants.dart';
import 'package:afn_test_admin/models/discussions_info_model.dart';

class DiscussionInfoDetail extends StatelessWidget {
  const DiscussionInfoDetail({Key? key, required this.info}) : super(key: key);

  final DiscussionInfoModel info;

  Widget _buildUserAvatar() {
    final imageSrc = info.imageSrc;
    
    // If no image or empty, use default
    if (imageSrc == null || imageSrc.isEmpty) {
      return Image.asset(
        'assets/images/photo1.jpg',
        height: 38,
        width: 38,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 38,
            width: 38,
            color: Colors.grey[300],
            child: Icon(Icons.person, size: 24, color: Colors.grey[600]),
          );
        },
      );
    }
    
    // Check if it's a network URL
    if (imageSrc.startsWith('http://') || imageSrc.startsWith('https://')) {
      return Image.network(
        imageSrc,
        height: 38,
        width: 38,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 38,
            width: 38,
            color: Colors.grey[200],
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Image.asset(
            'assets/images/photo1.jpg',
            height: 38,
            width: 38,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 38,
                width: 38,
                color: Colors.grey[300],
                child: Icon(Icons.person, size: 24, color: Colors.grey[600]),
              );
            },
          );
        },
      );
    }
    
    // Otherwise, treat as asset
    return Image.asset(
      imageSrc,
      height: 38,
      width: 38,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          'assets/images/photo1.jpg',
          height: 38,
          width: 38,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: 38,
              width: 38,
              color: Colors.grey[300],
              child: Icon(Icons.person, size: 24, color: Colors.grey[600]),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: appPadding),
      padding: EdgeInsets.all(appPadding / 2),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: _buildUserAvatar(),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: appPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.name!,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600
                    ),
                  ),

                  Text(
                    info.date!,
                    style: TextStyle(
                        color: textColor.withOpacity(0.5),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Icon(Icons.more_vert_rounded,color: textColor.withOpacity(0.5),size: 18,)
        ],
      ),
    );
  }
}
