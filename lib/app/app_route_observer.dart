import 'package:flutter/material.dart';

/// Shared navigator [RouteObserver] used by lifecycle-aware home animations
/// (e.g. pausing the Hero Soroban when another route covers Home).
final RouteObserver<ModalRoute<void>> appRouteObserver =
    RouteObserver<ModalRoute<void>>();
