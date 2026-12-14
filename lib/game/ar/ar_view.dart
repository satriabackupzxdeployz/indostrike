import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart' show OneSequenceGestureRecognizer;
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/constants.dart';
import '../../services/ar_session_service.dart';

/// Hybrid composition wajib: GLSurfaceView kamera tidak bisa dirender
/// lewat Virtual Display, jadi dipakai PlatformViewLink + AndroidViewSurface.
class ArCameraView extends StatefulWidget {
  const ArCameraView({
    super.key,
    required this.arSession,
    required this.fallback,
  });

  final ArSessionService arSession;
  final bool fallback;

  @override
  State<ArCameraView> createState() => _ArCameraViewState();
}

class _ArCameraViewState extends State<ArCameraView> {
  @override
  Widget build(BuildContext context) {
    return PlatformViewLink(
      viewType: AppConstants.arViewType,
      surfaceFactory:
          (BuildContext context, PlatformViewController controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          hitTestBehavior: PlatformViewHitTestBehavior.transparent,
          gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
        );
      },
      onCreatePlatformView: (PlatformViewCreationParams params) {
        final controller = PlatformViewsService.initSurfaceAndroidView(
          id: params.id,
          viewType: AppConstants.arViewType,
          layoutDirection: TextDirection.ltr,
          creationParams: <String, dynamic>{
            'mode': widget.fallback ? 'fallback' : 'ar'
          },
          creationParamsCodec: const StandardMessageCodec(),
          onFocus: () => params.onFocusChanged(true),
        );
        controller.addOnPlatformViewCreatedListener((int id) async {
          widget.arSession.attachView(id);
          await widget.arSession.start(fallback: widget.fallback);
          params.onPlatformViewCreated(id);
        });
        return controller;
      },
    );
  }
}
