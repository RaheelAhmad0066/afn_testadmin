import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class SpinkitLoader {
  static Widget get defaultLoader => SpinKitFadingCircle(
        color: Colors.purple,
        size: 50.0,
      );
  
  static Widget get smallLoader => SpinKitFadingCircle(
        color: Colors.purple,
        size: 30.0,
      );
  
  static Widget get largeLoader => SpinKitFadingCircle(
        color: Colors.purple,
        size: 70.0,
      );
  
  static Widget get buttonLoader => SizedBox(
        width: 20,
        height: 20,
        child: SpinKitFadingCircle(
          color: Colors.white,
          size: 20.0,
        ),
      );
}

