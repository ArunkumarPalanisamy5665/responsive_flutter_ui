import 'package:flutter/widgets.dart';
import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

Map<String, Object> readContextScaledValues(BuildContext context) {
  return <String, Object>{
    'w1': 1.w(context),
    'w12': 12.w(context),
    'h24': 24.h(context),
    'f24': 24.f(context),
    'r12': 12.r(context),
    'combined': 24.pt(context) + 16.px(context),
  };
}
