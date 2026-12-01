/// Whether the person asked the device for less animation.
library;

import 'package:flutter/material.dart';

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;
